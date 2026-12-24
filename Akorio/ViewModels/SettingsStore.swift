//
//  SettingsStore.swift
//  Akorio
//

import Foundation
import Observation

/// One-time explanations that open by themselves only until the user has seen them.
enum AppTip: String, Hashable {
    case rhythmPlayer
    case rhythmSession
}

/// The user's app-wide preferences. Values are mirrored here so screens can
/// read them before the database is ready (previews, tests); every change
/// is written straight through to the attached `AppSettings` row.
@Observable
final class SettingsStore {
    private(set) var metronomeSound: MetronomeSound = .click
    private(set) var hapticEnabled = true
    private(set) var defaultBpm = PracticeConfiguration.standard.bpm
    private(set) var defaultBeatsPerChord = PracticeConfiguration.standard.beatsPerChord
    private(set) var showChordDiagram = false
    private(set) var dailyGoalMinutes = DailyGoal.defaultMinutes
    private(set) var favoriteRhythmIDs: Set<String> = []
    /// `nil` until the user picks their own; sessions then use each level's defaults.
    private(set) var rhythmSessionChords: RhythmSessionChords?
    private(set) var seenTips: Set<AppTip> = []
    private(set) var profileName = ""
    private(set) var profilePhoto: Data?

    @ObservationIgnored private var record: AppSettings?

    func attach(_ record: AppSettings) {
        self.record = record
        metronomeSound = record.metronomeSound
        hapticEnabled = record.hapticEnabled
        defaultBpm = record.defaultBpm
        defaultBeatsPerChord = record.defaultBeatsPerChord
        showChordDiagram = record.showChordDiagram
        dailyGoalMinutes = record.dailyGoalMinutes
        favoriteRhythmIDs = Set(record.favoriteRhythmIDs)
        rhythmSessionChords = RhythmSessionChords(stored: record.rhythmSessionChords)
        seenTips = Set(record.seenTipIDs.compactMap { AppTip(rawValue: $0) })
        profileName = record.profileName
        profilePhoto = record.profilePhoto
    }

    func selectProfileName(_ name: String) {
        profileName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        record?.profileName = profileName
    }

    func selectProfilePhoto(_ photo: Data?) {
        profilePhoto = photo
        record?.profilePhoto = photo
    }

    func markTipSeen(_ tip: AppTip) {
        seenTips.insert(tip)
        record?.seenTipIDs = seenTips.map(\.rawValue).sorted()
    }

    func selectRhythmSessionChords(_ chords: RhythmSessionChords) {
        rhythmSessionChords = chords
        record?.rhythmSessionChords = chords.stored
    }

    func selectDailyGoal(minutes: Int) {
        dailyGoalMinutes = max(1, minutes)
        record?.dailyGoalMinutes = dailyGoalMinutes
    }

    func toggleFavoriteRhythm(id: String) {
        if favoriteRhythmIDs.contains(id) {
            favoriteRhythmIDs.remove(id)
        } else {
            favoriteRhythmIDs.insert(id)
        }
        record?.favoriteRhythmIDs = favoriteRhythmIDs.sorted()
    }

    func selectMetronomeSound(_ sound: MetronomeSound) {
        metronomeSound = sound
        record?.metronomeSound = sound
    }

    func toggleHaptic() {
        hapticEnabled.toggle()
        record?.hapticEnabled = hapticEnabled
    }

    func toggleShowChordDiagram() {
        showChordDiagram.toggle()
        record?.showChordDiagram = showChordDiagram
    }

    func changeDefaultBpm(by delta: Int) {
        defaultBpm = (defaultBpm + delta).clamped(to: PracticeConfiguration.bpmRange)
        record?.defaultBpm = defaultBpm
    }

    func changeDefaultBeatsPerChord(by delta: Int) {
        defaultBeatsPerChord = (defaultBeatsPerChord + delta)
            .clamped(to: PracticeConfiguration.beatsPerChordRange)
        record?.defaultBeatsPerChord = defaultBeatsPerChord
    }
}
