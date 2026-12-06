//
//  RhythmFilter.swift
//  Akorio
//

import Foundation

enum RhythmSort: CaseIterable, Hashable {
    case recommended
    case hardestFirst
    case slowestFirst

    var title: String {
        switch self {
        case .recommended: String(localized: "Önerilen")
        case .hardestFirst: String(localized: "Zordan kolaya")
        case .slowestFirst: String(localized: "Yavaştan hızlıya")
        }
    }
}

/// The explore list's filter bar; `nil` means "all".
struct RhythmFilter: Equatable {
    var level: RhythmLevel?
    var meter: RhythmMeter?
    var style: RhythmStyle?
    var favoritesOnly = false
    var sort: RhythmSort = .recommended

    var isFiltering: Bool {
        level != nil || meter != nil || style != nil
    }

    func apply(to patterns: [RhythmPattern], favorites: Set<String>) -> [RhythmPattern] {
        let matching = patterns.filter { pattern in
            if let level, pattern.level != level { return false }
            if let meter, pattern.meter != meter { return false }
            if let style, pattern.style != style { return false }
            return !favoritesOnly || favorites.contains(pattern.id)
        }

        // Swift's sort isn't stable, so ties fall back to the catalog's teaching order.
        let order = Dictionary(uniqueKeysWithValues: patterns.enumerated().map { ($1.id, $0) })
        func teachingOrder(_ lhs: RhythmPattern, _ rhs: RhythmPattern) -> Bool {
            order[lhs.id, default: 0] < order[rhs.id, default: 0]
        }

        switch sort {
        case .recommended:
            return matching
        case .hardestFirst:
            return matching.sorted {
                $0.level != $1.level ? $0.level > $1.level : teachingOrder($0, $1)
            }
        case .slowestFirst:
            return matching.sorted {
                $0.suggestedBPM != $1.suggestedBPM ? $0.suggestedBPM < $1.suggestedBPM : teachingOrder($0, $1)
            }
        }
    }
}
