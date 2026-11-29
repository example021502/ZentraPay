package com.zentrapay.backend.config;

import org.hibernate.cfg.AvailableSettings;
import org.hibernate.type.format.jackson.Jackson3JsonFormatMapper;
import org.springframework.boot.hibernate.autoconfigure.HibernatePropertiesCustomizer;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

// The jsonb columns hold Jackson 3 types (tools.jackson), so Hibernate must read and write them with Jackson 3.
// Left to itself it picks Jackson 2 (present for JJWT), which cannot build a tools.jackson JsonNode.
@Configuration
public class JsonColumnsConfig {

    @Bean
    public HibernatePropertiesCustomizer jsonColumnsWithJackson3() {
        return properties -> properties.put(AvailableSettings.JSON_FORMAT_MAPPER, new Jackson3JsonFormatMapper());
    }
}
