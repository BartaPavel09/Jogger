package com.pavel.jogger.persistence.mapper;

import com.pavel.jogger.persistence.entity.ActivityEntity;
import com.pavel.jogger.persistence.entity.RunnerEntity;
import com.pavel.jogger.web.dto.activity.ActivityResponse;
import org.junit.jupiter.api.Test;

import java.time.LocalDate;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;

class ActivityMapperTest {

    @Test
    void toResponse_maps_routePoints_and_calculates_pace() {
        RunnerEntity runner = new RunnerEntity("alex", "alex@test.com", "hash");
        ActivityEntity entity = new ActivityEntity(5.0, 1500, LocalDate.of(2026, 12, 21));
        entity.setRoute("River Loop");
        entity.setRoutePoints("[[45.75,21.22],[45.76,21.23]]");
        entity.setRunner(runner);

        ActivityResponse response = ActivityMapper.toResponse(entity);

        assertEquals(5.0, response.getPace());
        assertEquals("[[45.75,21.22],[45.76,21.23]]", response.getRoutePoints());
        assertEquals("alex", response.getRunnerUsername());
    }

    @Test
    void toResponse_allows_null_routePoints() {
        ActivityEntity entity = new ActivityEntity(4.0, 1200, LocalDate.of(2026, 12, 21));

        ActivityResponse response = ActivityMapper.toResponse(entity);

        assertNull(response.getRoutePoints());
        assertEquals(5.0, response.getPace());
    }
}
