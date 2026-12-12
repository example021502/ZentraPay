package com.zentrapay.backend.repository;

import com.zentrapay.backend.entity.LoginHistoryModel;
import com.zentrapay.backend.entity.UserModel;
import com.zentrapay.backend.services.common.Datatypes;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface LoginHistoryRepository extends JpaRepository<LoginHistoryModel, UUID> {

}
