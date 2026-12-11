package com.pavel.jogger.service;

import com.pavel.jogger.persistence.entity.ActivityEntity;
import com.pavel.jogger.persistence.entity.RunnerEntity;
import com.pavel.jogger.persistence.repository.ActivityRepository;
import com.pavel.jogger.persistence.repository.RunnerRepository;
import org.junit.jupiter.api.Test;

import java.time.LocalDate;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

class ActivityServiceTest {

    @Test
    void addActivity_saves_activity() {
        ActivityRepository activityRepo = mock(ActivityRepository.class);
        RunnerRepository runnerRepo = mock(RunnerRepository.class);
        BadgeService badgeService = mock(BadgeService.class);

        ActivityService service = new ActivityService(activityRepo, runnerRepo, badgeService);

        RunnerEntity runner = new RunnerEntity("user", "u@test.com", "hash");
        when(runnerRepo.findById(1L)).thenReturn(Optional.of(runner));

        when(activityRepo.save(any(ActivityEntity.class))).thenAnswer(i -> i.getArguments()[0]);

        service.addActivity(
                1L,
                3.0,
                900,
                LocalDate.now(),
                "Park Run",
                null
        );

        verify(activityRepo).save(any(ActivityEntity.class));
        verify(badgeService).evaluateBadgesAsync(any(), any());
    }

    @Test
    void addActivity_saves_routePoints() {
        ActivityRepository activityRepo = mock(ActivityRepository.class);
        RunnerRepository runnerRepo = mock(RunnerRepository.class);
        BadgeService badgeService = mock(BadgeService.class);

        ActivityService service = new ActivityService(activityRepo, runnerRepo, badgeService);

        RunnerEntity runner = new RunnerEntity("user", "u@test.com", "hash");
        when(runnerRepo.findById(1L)).thenReturn(Optional.of(runner));
        when(activityRepo.save(any(ActivityEntity.class))).thenAnswer(i -> i.getArguments()[0]);

        String points = "[[45.75,21.22],[45.76,21.23]]";
        ActivityEntity saved = service.addActivity(
                1L,
                3.0,
                900,
                LocalDate.now(),
                "Park Run",
                null,
                points
        );

        assertEquals(points, saved.getRoutePoints());
    }

    @Test
    void updateActivity_preserves_routePoints_when_null() {
        ActivityRepository activityRepo = mock(ActivityRepository.class);
        RunnerRepository runnerRepo = mock(RunnerRepository.class);
        BadgeService badgeService = mock(BadgeService.class);

        ActivityService service = new ActivityService(activityRepo, runnerRepo, badgeService);

        RunnerEntity runner = new RunnerEntity("user", "u@test.com", "hash");
        String existingPoints = "[[45.75,21.22],[45.76,21.23]]";
        ActivityEntity existing = new ActivityEntity(3.0, 900, LocalDate.now());
        existing.setRunner(runner);
        existing.setRoutePoints(existingPoints);

        when(activityRepo.findById(10L)).thenReturn(Optional.of(existing));
        when(activityRepo.save(any(ActivityEntity.class))).thenAnswer(i -> i.getArguments()[0]);

        ActivityEntity updated = service.updateActivity(10L, 4.0, 1200, null, "Updated", null, null);

        assertEquals(existingPoints, updated.getRoutePoints());
        assertEquals(4.0, updated.getDistanceKm());
    }
}