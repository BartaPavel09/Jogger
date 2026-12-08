package com.pavel.jogger.service;

import com.pavel.jogger.persistence.repository.ActivityRepository;
import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

class ChartServiceTest {

    @Test
    void getRunnerStats_returns_three_charts() {
        ActivityRepository repo = mock(ActivityRepository.class);

        when(repo.totalDistance(1L)).thenReturn(10.0);
        when(repo.totalActivities(1L)).thenReturn(5L);
        when(repo.totalDurationSec(1L)).thenReturn(3600L);

        ChartService service = new ChartService(repo);

        var charts = service.getRunnerStats(1L);

        assertEquals(3, charts.size());
    }
}