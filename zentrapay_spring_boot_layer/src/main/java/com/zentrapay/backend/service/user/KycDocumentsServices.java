package com.zentrapay.backend.service.user;

import com.zentrapay.backend.dto.ReviewOfficer.DetailedUserInformationDTO;
import com.zentrapay.backend.dto.user.UserDTO;
import com.zentrapay.backend.entity.KYCDocumentModel;
import com.zentrapay.backend.entity.UserModel;
import com.zentrapay.backend.entity.UserProfileModel;
import com.zentrapay.backend.exception.ResourceNotFoundException;
import com.zentrapay.backend.repository.KYCDocumentRepository;
import com.zentrapay.backend.repository.UserRepository;
import com.zentrapay.backend.service.common.Datatypes;
import com.zentrapay.backend.service.notification.NotificationsService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.io.UncheckedIOException;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;

/**
 * Identity documents and their review.
 * <p>
 * Saving details or uploading images never raises a user's tier. Once nothing required is missing the
 * documents are queued ({@code SUBMITTED}) and only a KYC officer's approval grants tier 2.
 * Images are kept on the external image host; only their addresses are stored here.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class KycDocumentsServices {

    public static final Set<String> VALID_TYPES = Set.of("id-front", "id-back", "selfie");

    private static final Set<String> ALLOWED_CONTENT_TYPES = Set.of(
            "image/jpeg", "image/jpg", "image/png", "image/webp", "image/heic", "image/heif", "application/pdf");

    private final KYCDocumentRepository kycDocuments;
    private final UserProfileServices userProfileServices;
    private final UserRepository users;
    private final NotificationsService notificationsService;
    private final ImageHostingService imageHostingService;

    // ====================================================================
    // The user's side
    // ====================================================================

    @Transactional(readOnly = true)
    public Optional<KYCDocumentModel> findDocument(UUID userId) {
        return kycDocuments.findFirstByUserIdOrderBySubmittedAtDesc(userId);
    }

    // The user's document record, or a new one that is not saved yet
    private KYCDocumentModel documentOf(UUID userId) {
        return kycDocuments.findFirstByUserIdOrderBySubmittedAtDesc(userId).orElseGet(() -> {
            KYCDocumentModel doc = new KYCDocumentModel();
            doc.setUserId(userId);
            return doc;
        });
    }

    // Saves the identity document details that were sent. True when one of them changed
    @Transactional
    public boolean updateDocuments(UUID userId, String documentType, String documentNumber,
                                   LocalDate expirationDate, String issuingCountryCode) {
        Datatypes.KYCDocumentType type = parseDocumentType(documentType);
        boolean hasNumber = documentNumber != null && !documentNumber.isBlank();
        boolean hasCountry = issuingCountryCode != null && !issuingCountryCode.isBlank();
        if (type == null && !hasNumber && expirationDate == null && !hasCountry) {
            return false;
        }
        if (expirationDate != null && expirationDate.isBefore(LocalDate.now())) {
            throw new IllegalArgumentException("This ID document has expired");
        }
        KYCDocumentModel d = documentOf(userId);
        boolean changed = false;
        if (type != null && type != d.getDocumentType()) {
            d.setDocumentType(type);
            changed = true;
        }
        if (hasNumber && !documentNumber.trim().equals(d.getDocumentNumber())) {
            d.setDocumentNumber(documentNumber.trim());
            changed = true;
        }
        if (expirationDate != null && !expirationDate.equals(d.getDocumentExpirationDate())) {
            d.setDocumentExpirationDate(expirationDate);
            changed = true;
        }
        if (hasCountry && !issuingCountryCode.trim().equalsIgnoreCase(d.getDocumentIssuingCountry())) {
            d.setDocumentIssuingCountry(issuingCountryCode.trim().toUpperCase(Locale.ROOT));
            changed = true;
        }
        if (changed) {
            kycDocuments.save(d);
        }
        return changed;
    }

    // Not one transaction: no database connection is held while the image host is being called
    public void upload(UUID userId, String type, MultipartFile file) {
        String imageType = requireValidType(type);
        if (file == null || file.isEmpty()) {
            throw new IllegalArgumentException("No file was uploaded");
        }
        String contentType = file.getContentType() == null ? "" : file.getContentType().toLowerCase(Locale.ROOT);
        if (!ALLOWED_CONTENT_TYPES.contains(contentType)) {
            throw new IllegalArgumentException("Please upload a photo (JPG, PNG, WEBP) or a PDF");
        }
        requireUser(userId);

        byte[] bytes;
        try {
            bytes = file.getBytes();
        } catch (IOException e) {
            throw new UncheckedIOException("Could not read the uploaded document, please try again", e);
        }

        log.info("Uploading KYC document {} for user {}", imageType, userId);
        // Host first: if it refuses the image nothing is saved
        ImageHostingService.HostedImage hosted =
                imageHostingService.upload(file.getOriginalFilename(), imageType, bytes);
        if (hosted == null) {
            throw new IllegalStateException("File could not be uploaded, please try again later");
        }

        KYCDocumentModel doc = documentOf(userId);
        switch (imageType) {
            case "id-front" -> doc.setFrontImageUrl(hosted.url());
            case "id-back" -> doc.setBackImageUrl(hosted.url());
            default -> doc.setSelfieImageUrl(hosted.url());
        }
        kycDocuments.save(doc);
        refreshSubmission(userId, true);
    }

    /**
     * Queues complete documents for review. It never touches the tier.
     *
     * @param documentsChanged true when an identity detail or image was just replaced. Documents an officer
     *                         already verified stay verified after other profile edits, but are sent back
     *                         for review when the identity documents themselves change.
     */
    @Transactional
    public void refreshSubmission(UUID userId, boolean documentsChanged) {
        KYCDocumentModel doc = findDocument(userId).orElse(null);
        if (doc == null) {
            return;
        }
        UserProfileModel profile = userProfileServices.findProfile(userId).orElse(null);
        boolean complete = missingRequirements(profile, doc).isEmpty();
        Datatypes.KYCDocumentVerificationStatus status = doc.getVerificationStatus();
        boolean verified = status == Datatypes.KYCDocumentVerificationStatus.VERIFIED;

        if (verified && !documentsChanged) {
            return;
        }
        if (complete) {
            if (status != Datatypes.KYCDocumentVerificationStatus.SUBMITTED) {
                setStatus(doc, Datatypes.KYCDocumentVerificationStatus.SUBMITTED);
                doc.setKycReviewNote(null);
                doc.setRejectionReason(null);
                kycDocuments.save(doc);
                log.info("KYC documents of user {} are complete and queued for review", userId);
            }
        } else if (status == Datatypes.KYCDocumentVerificationStatus.SUBMITTED || verified) {
            setStatus(doc, Datatypes.KYCDocumentVerificationStatus.PENDING);
            kycDocuments.save(doc);
        }
    }

    // The address of an image the caller uploaded earlier
    @Transactional(readOnly = true)
    public String retrieveUrl(UUID userId, String type) {
        String imageType = requireValidType(type);
        String url = findDocument(userId).map(d -> switch (imageType) {
            case "id-front" -> d.getFrontImageUrl();
            case "id-back" -> d.getBackImageUrl();
            default -> d.getSelfieImageUrl();
        }).orElse(null);
        if (url == null || url.isBlank()) {
            throw new ResourceNotFoundException("No " + imageType + " document has been uploaded yet");
        }
        return url;
    }

    // What is still needed before an officer can review; empty means complete
    public List<String> missingRequirements(UserProfileModel p, KYCDocumentModel d) {
        List<String> missing = new ArrayList<>();
        if (p == null || p.getDateOfBirth() == null) missing.add("Date of birth");
        if (p == null || blank(p.getAddressLine1())) missing.add("Address");
        if (p == null || blank(p.getCityName())) missing.add("City");
        if (p == null || blank(p.getOccupationTitle())) missing.add("Occupation");
        if (d == null || d.getDocumentType() == null) missing.add("ID document type");
        if (d == null || blank(d.getDocumentNumber())) missing.add("ID document number");
        if (d == null || blank(d.getFrontImageUrl())) missing.add("ID front image");
        if (d == null || blank(d.getBackImageUrl())) missing.add("ID back image");
        if (d == null || blank(d.getSelfieImageUrl())) missing.add("Selfie");
        return missing;
    }

    // ====================================================================
    // The officer's side
    // ====================================================================

    @Transactional(readOnly = true)
    public List<KYCDocumentModel> getQueue(Datatypes.UserType userType, Datatypes.KYCDocumentVerificationStatus status,
                                           int limit, int offset) {
        requireOfficer(userType);
        Datatypes.KYCDocumentVerificationStatus wanted =
                status == null ? Datatypes.KYCDocumentVerificationStatus.SUBMITTED : status;
        int size = Math.clamp(limit, 1, 100);
        // Oldest first, so submissions are reviewed in order
        return kycDocuments.findByVerificationStatusOrderByUpdatedAtAsc(
                wanted, PageRequest.of(Math.max(offset, 0) / size, size));
    }

    @Transactional(readOnly = true)
    public DetailedUserInformationDTO getUserInformation(Datatypes.UserType type, UUID userId) {
        requireOfficer(type);
        UserModel u = requireUser(userId);
        UserDTO account = new UserDTO(u.getId(), u.getFirstName(), u.getLastName(), u.getEmail(), u.getPhoneNumber(),
                u.getCountryCode(), u.getCreatedAt(), u.getStatus(), u.getUserType(), u.getKycTier());
        return new DetailedUserInformationDTO(account,
                userProfileServices.findProfile(userId).orElse(null),
                findDocument(userId).orElse(null));
    }

    // The officer is satisfied: the documents are marked verified and the user gets tier 2
    @Transactional
    public void approve(Datatypes.UserType type, UUID officerId, UUID userId, String note) {
        requireOfficer(type);
        requireNotSelf(officerId, userId);
        UserModel user = requireUser(userId);
        KYCDocumentModel doc = findDocument(userId)
                .orElseThrow(() -> new ResourceNotFoundException("This user has not submitted any documents"));
        if (doc.getVerificationStatus() != Datatypes.KYCDocumentVerificationStatus.SUBMITTED) {
            throw new IllegalArgumentException("These documents are not waiting for review");
        }
        List<String> missing = missingRequirements(userProfileServices.findProfile(userId).orElse(null), doc);
        if (!missing.isEmpty()) {
            throw new IllegalArgumentException("This profile is not complete yet: " + String.join(", ", missing));
        }
        setStatus(doc, Datatypes.KYCDocumentVerificationStatus.VERIFIED);
        review(doc, officerId, trimmedOrNull(note));
        doc.setRejectionReason(null);
        kycDocuments.save(doc);

        user.setKycTier((short) 2);
        users.save(user);

        notify(userId, "Identity verified",
                "Your documents were checked and approved. Your higher account limits are now active.");
        log.info("KYC of user {} approved by officer {} - tier 2 granted", userId, officerId);
    }

    // The documents do not check out: the user is told why and can resubmit
    @Transactional
    public void reject(Datatypes.UserType callerType, UUID officerId, UUID userId, String reason) {
        requireOfficer(callerType);
        requireNotSelf(officerId, userId);
        String why = trimmedOrNull(reason);
        if (why == null) {
            throw new IllegalArgumentException("Please give a reason so the user knows what to fix");
        }
        UserModel user = requireUser(userId);
        KYCDocumentModel doc = findDocument(userId)
                .orElseThrow(() -> new ResourceNotFoundException("This user has not submitted any documents"));
        setStatus(doc, Datatypes.KYCDocumentVerificationStatus.REJECTED);
        review(doc, officerId, why);
        doc.setRejectionReason(clip(why));
        kycDocuments.save(doc);

        // A rejected review withdraws any tier-2 access granted earlier
        user.setKycTier((short) 1);
        users.save(user);

        notify(userId, "Verification needs attention",
                "We could not verify your documents: " + why + " Please update them and submit again.");
        log.info("KYC of user {} rejected by officer {}", userId, officerId);
    }

    // ====================================================================
    // Helpers
    // ====================================================================

    private static void setStatus(KYCDocumentModel doc, Datatypes.KYCDocumentVerificationStatus status) {
        doc.setVerificationStatus(status);
        doc.setKycStatus(status);
    }

    private static void review(KYCDocumentModel doc, UUID officerId, String note) {
        doc.setKycReviewedAt(LocalDateTime.now());
        doc.setKycReviewedBy(officerId);
        doc.setKycReviewNote(clip(note));
    }

    private static String clip(String note) {
        return note != null && note.length() > 500 ? note.substring(0, 500) : note;
    }

    static Datatypes.KYCDocumentType parseDocumentType(String value) {
        if (value == null || value.isBlank()) {
            return null;
        }
        String text = value.toLowerCase(Locale.ROOT).replaceAll("[^a-z]", "");
        if (text.contains("passport")) {
            return Datatypes.KYCDocumentType.PASSPORT;
        }
        if (text.startsWith("driv")) {
            return Datatypes.KYCDocumentType.DRIVER_LICENCE;
        }
        if (text.contains("national") || text.contains("ghanacard") || text.equals("idcard")) {
            return Datatypes.KYCDocumentType.NATIONAL_ID;
        }
        throw new IllegalArgumentException("The ID document type must be passport, national ID or driver's licence");
    }

    private UserModel requireUser(UUID userId) {
        return users.findById(userId).orElseThrow(() -> new ResourceNotFoundException("User not found"));
    }

    private static void requireOfficer(Datatypes.UserType type) {
        if (type != Datatypes.UserType.KYC_OFFICER && type != Datatypes.UserType.ADMIN) {
            // Same answer as an unknown route, so the review API is not advertised to ordinary users
            throw new ResourceNotFoundException("Resource not found");
        }
    }

    private static void requireNotSelf(UUID officerId, UUID userId) {
        if (officerId != null && officerId.equals(userId)) {
            throw new IllegalArgumentException("You cannot review your own documents");
        }
    }

    private void notify(UUID userId, String title, String message) {
        notificationsService.pushNotification(userId, title, message, Datatypes.NotificationTypes.KYC_UPDATE, null);
    }

    private static String requireValidType(String type) {
        String normalised = type == null ? "" : type.toLowerCase(Locale.ROOT);
        if (!VALID_TYPES.contains(normalised)) {
            throw new IllegalArgumentException("Unknown document type (expected id-front, id-back or selfie)");
        }
        return normalised;
    }

    private static boolean blank(String s) {
        return s == null || s.isBlank();
    }

    private static String trimmedOrNull(String s) {
        return s == null || s.isBlank() ? null : s.trim();
    }
}
