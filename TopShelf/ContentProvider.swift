import TVServices

/// Fills the Top Shelf with your saved workouts when Workout Timer is in the top
/// row of the Apple TV home screen. Selecting a card (or pressing Play on it) opens
/// the app and starts that workout.
final class ContentProvider: TVTopShelfContentProvider {
    override func loadTopShelfContent() async -> TVTopShelfContent? {
        topShelfLog.notice("Top Shelf extension asked for content")
        let (workouts, status) = TopShelfStore.loadWithStatus()
        topShelfLog.notice("Top Shelf has \(workouts.count) workout(s)")

        // TEMPORARY troubleshooting: if the saved list can't be read, show a card with
        // the keychain status code instead of silently falling back to the banner.
        if status != errSecSuccess {
            let item = TVTopShelfSectionedItem(identifier: "status")
            item.title = "Top Shelf can't read saved workouts (code \(status))"
            item.imageShape = .hdtv
            if let url = Bundle.main.url(forResource: "card-rest-2x", withExtension: "png") {
                item.setImageURL(url, for: .screenScale2x)
            }
            let section = TVTopShelfItemCollection(items: [item])
            section.title = "Workout Timer"
            return TVTopShelfSectionedContent(sections: [section])
        }

        // No saved workouts: returning nil shows the app's static top shelf banner.
        guard !workouts.isEmpty else { return nil }

        let items: [TVTopShelfSectionedItem] = workouts.map { workout in
            let item = TVTopShelfSectionedItem(identifier: workout.id)
            item.title = workout.title
            item.imageShape = .hdtv
            if let url = Bundle.main.url(forResource: "card-\(workout.kind)-1x", withExtension: "png") {
                item.setImageURL(url, for: .screenScale1x)
            }
            if let url = Bundle.main.url(forResource: "card-\(workout.kind)-2x", withExtension: "png") {
                item.setImageURL(url, for: .screenScale2x)
            }
            let action = TVTopShelfAction(url: TopShelfStore.startURL(for: workout.id))
            item.displayAction = action
            item.playAction = action
            return item
        }

        let section = TVTopShelfItemCollection(items: items)
        section.title = "Saved Workouts"
        return TVTopShelfSectionedContent(sections: [section])
    }
}
