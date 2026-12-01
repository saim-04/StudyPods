package com.example.ui.theme

import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color

private val StudyPodsLightScheme = lightColorScheme(
    primary = StudyPrimary,
    onPrimary = Color.White,
    primaryContainer = StudyTagBg,
    onPrimaryContainer = StudyPrimary,
    secondary = StudyStatCard,
    onSecondary = StudyText,
    background = StudyBackground,
    onBackground = StudyText,
    surface = StudyBackground,
    onSurface = StudyText,
    surfaceVariant = StudyCard,
    onSurfaceVariant = StudyMutedText,
    error = StudyError,
    onError = Color.White,
)

@Composable
fun MyApplicationTheme(
    content: @Composable () -> Unit,
) {
    MaterialTheme(
        colorScheme = StudyPodsLightScheme,
        typography = Typography,
        content = content,
    )
}
