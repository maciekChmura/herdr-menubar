import AppKit
import Testing
@testable import HerdrMenubar

@MainActor
struct StatusDotsViewTests {
    let height: CGFloat = 22

    @Test func showsOneDotPerAgentInHerdrsOrder() {
        let view = StatusDotsView()
        let width = view.show(.dots([pane("a", .working), pane("b", .idle), pane("c", .blocked)]), animationsEnabled: true, height: height)

        #expect(view.shownKeys == ["a", "b", "c"])
        #expect(width == 2 * DotsImage.padding + 3 * DotsImage.diameter + 2 * DotsImage.spacing)
    }

    @Test func workingDotsBreatheAndBlockedDotsSendRings() {
        let view = StatusDotsView()
        view.show(.dots([pane("a", .working), pane("b", .blocked), pane("c", .idle)]), animationsEnabled: true, height: height)

        #expect(view.dotAnimationKeys(for: "a") == ["breathing"])
        #expect(view.ringAnimationKeys(for: "b") == ["ping"])
        #expect(view.dotAnimationKeys(for: "c").isEmpty)
        #expect(view.ringAnimationKeys(for: "c").isEmpty)
    }

    @Test func nothingAnimatesWhenAnimationIsOff() {
        let view = StatusDotsView()
        view.show(.dots([pane("a", .working), pane("b", .blocked)]), animationsEnabled: false, height: height)
        view.show(.dots([pane("a", .done), pane("b", .blocked)]), animationsEnabled: false, height: height)

        #expect(view.dotAnimationKeys(for: "a").isEmpty)
        #expect(view.ringAnimationKeys(for: "b").isEmpty)
    }

    @Test func theFirstShowNeitherFadesNorPops() {
        let view = StatusDotsView()
        view.show(.dots([pane("a", .done)]), animationsEnabled: true, height: height)

        #expect(view.dotAnimationKeys(for: "a").isEmpty)
    }

    @Test func aDotThatFinishesFadesAndPops() {
        let view = StatusDotsView()
        view.show(.dots([pane("a", .working)]), animationsEnabled: true, height: height)
        view.show(.dots([pane("a", .done)]), animationsEnabled: true, height: height)

        let keys = view.dotAnimationKeys(for: "a")
        #expect(keys.contains("pop"))
        #expect(keys.contains("fadeFill"))
        #expect(!keys.contains("breathing"), "A done dot stops breathing")
    }

    @Test func otherChangesFadeWithoutPopping() {
        let view = StatusDotsView()
        view.show(.dots([pane("a", .working)]), animationsEnabled: true, height: height)
        view.show(.dots([pane("a", .blocked)]), animationsEnabled: true, height: height)

        #expect(view.dotAnimationKeys(for: "a").contains("fadeFill"))
        #expect(!view.dotAnimationKeys(for: "a").contains("pop"))
        #expect(view.ringAnimationKeys(for: "a") == ["ping"])
    }

    @Test func aNewlyDetectedAgentDoesNotPop() {
        let view = StatusDotsView()
        view.show(.dots([pane("a", .idle)]), animationsEnabled: true, height: height)
        view.show(.dots([pane("a", .idle), pane("b", .done)]), animationsEnabled: true, height: height)

        #expect(view.dotAnimationKeys(for: "b").isEmpty)
    }

    @Test func goneAgentsLoseTheirDots() {
        let view = StatusDotsView()
        view.show(.dots([pane("a", .idle), pane("b", .idle)]), animationsEnabled: true, height: height)
        view.show(.dots([pane("b", .idle)]), animationsEnabled: true, height: height)

        #expect(view.shownKeys == ["b"])
    }

    @Test func afterAResetNothingFadesOrPops() {
        let view = StatusDotsView()
        view.show(.dots([pane("a", .working)]), animationsEnabled: true, height: height)
        view.reset()
        view.show(.dots([pane("a", .done)]), animationsEnabled: true, height: height)

        #expect(view.dotAnimationKeys(for: "a").isEmpty)
    }

    @Test func countsShowADotAndANumberPerState() {
        let view = StatusDotsView()
        let width = view.show(.counts([count(.blocked, 1), count(.working, 12)], inBackground: 0), animationsEnabled: true, height: height)

        #expect(view.shownKeys == ["state:blocked", "state:working"])
        #expect(view.countTexts == ["1", "12"])
        #expect(width > 2 * DotsImage.padding + 2 * (DotsImage.diameter + DotsImage.countGap) + DotsImage.groupGap)
    }

    @Test func theDoneCountPopsWhenAnotherAgentFinishes() {
        let view = StatusDotsView()
        view.show(.counts([count(.working, 2)], inBackground: 0), animationsEnabled: true, height: height)
        view.show(.counts([count(.working, 1), count(.done, 1)], inBackground: 0), animationsEnabled: true, height: height)
        #expect(view.dotAnimationKeys(for: "state:done").contains("pop"), "The first agent to finish brings in the done dot")

        view.show(.counts([count(.done, 2)], inBackground: 0), animationsEnabled: true, height: height)
        #expect(view.dotAnimationKeys(for: "state:done").contains("pop"))
        #expect(view.countTexts == ["2"])
    }

    @Test func anAgentWithBackgroundJobsGetsABreathingRingAroundItsDot() {
        let view = StatusDotsView()
        view.show(.dots([pane("a", .done, jobs: true), pane("b", .idle)]), animationsEnabled: true, height: height)

        #expect(view.showsJobRing(for: "a"))
        #expect(view.jobRingAnimationKeys(for: "a") == ["breathing"])
        #expect(view.dotAnimationKeys(for: "a").isEmpty, "The dot itself stays still, like any done dot")
        #expect(!view.showsJobRing(for: "b"))
        #expect(view.jobRingAnimationKeys(for: "b").isEmpty)
    }

    @Test func theRingStaysStillWhenAnimationIsOff() {
        let view = StatusDotsView()
        view.show(.dots([pane("a", .idle, jobs: true)]), animationsEnabled: false, height: height)

        #expect(view.showsJobRing(for: "a"))
        #expect(view.jobRingAnimationKeys(for: "a").isEmpty)
    }

    @Test func theRingGoesAwayWithTheJobs() {
        let view = StatusDotsView()
        view.show(.dots([pane("a", .done, jobs: true)]), animationsEnabled: true, height: height)
        view.show(.dots([pane("a", .working)]), animationsEnabled: true, height: height)

        #expect(!view.showsJobRing(for: "a"))
        #expect(view.jobRingAnimationKeys(for: "a").isEmpty)
        #expect(view.dotAnimationKeys(for: "a").contains("breathing"))
    }

    @Test func aRingedDotTakesTheRingsRoomSoRingsNeverTouch() {
        let view = StatusDotsView()
        let plain = view.show(.dots([pane("a", .done), pane("b", .done)]), animationsEnabled: true, height: height)
        view.reset()
        let ringed = view.show(.dots([pane("a", .done, jobs: true), pane("b", .done, jobs: true)]), animationsEnabled: true, height: height)

        #expect(ringed == plain + 4 * DotsImage.jobRingExtent)
    }

    @Test func countsShowAgentsWithBackgroundJobsAfterWorking() {
        let view = StatusDotsView()
        view.show(.counts([count(.blocked, 1), count(.working, 2), count(.done, 3)], inBackground: 2), animationsEnabled: true, height: height)

        #expect(view.shownKeys == ["state:blocked", "state:working", StatusDotsView.backgroundKey, "state:done"])
        #expect(view.countTexts == ["1", "2", "2", "3"])
        #expect(view.showsJobRing(for: StatusDotsView.backgroundKey))
        #expect(!view.showsDot(for: StatusDotsView.backgroundKey), "Only the ring, so it reads as \"in background\"")
        #expect(view.jobRingAnimationKeys(for: StatusDotsView.backgroundKey) == ["breathing"])
        #expect(!view.showsJobRing(for: "state:done"))
    }

    @Test func countsLeaveOutTheBackgroundCountWhenItIsZero() {
        let view = StatusDotsView()
        view.show(.counts([count(.done, 1)], inBackground: 1), animationsEnabled: true, height: height)
        view.show(.counts([count(.done, 1)], inBackground: 0), animationsEnabled: true, height: height)

        #expect(view.shownKeys == ["state:done"])
    }

    // MARK: Kitchen icons

    @Test func iconsShowASymbolAndANumberPerState() {
        let view = StatusDotsView()
        let width = view.show(.icons([count(.blocked, 1), count(.working, 12), count(.done, 2)], inBackground: 0), animationsEnabled: true, height: height)

        let keys = [AgentStatus.blocked, .working, .done].map(StatusDotsView.iconKey(for:))
        #expect(view.shownKeys == keys)
        #expect(keys.map { view.iconSymbol(for: $0) } == ["hand.raised.fill", "frying.pan.fill", "bell.fill"])
        #expect(view.countTexts == ["1", "12", "2"])
        #expect(keys.allSatisfy { !view.showsDot(for: $0) && !view.showsJobRing(for: $0) }, "The icon replaces the dot")

        let symbols = ["hand.raised.fill", "frying.pan.fill", "bell.fill"].map { KitchenIcons.size(of: $0).width }.reduce(0, +)
        #expect(width > 2 * DotsImage.padding + symbols + 3 * DotsImage.countGap + 2 * DotsImage.groupGap)
    }

    @Test func thePanBreathesTheHandWavesAndTheBellHangsStill() {
        let view = StatusDotsView()
        view.show(.icons([count(.blocked, 1), count(.working, 1), count(.done, 1)], inBackground: 0), animationsEnabled: true, height: height)

        #expect(view.iconAnimationKeys(for: StatusDotsView.iconKey(for: .working)) == ["breathing"])
        #expect(view.iconAnimationKeys(for: StatusDotsView.iconKey(for: .blocked)) == ["wave"])
        #expect(view.iconAnimationKeys(for: StatusDotsView.iconKey(for: .done)).isEmpty, "The first show doesn't ring the bell")
    }

    @Test func theBellRingsWhenAnotherAgentFinishes() {
        let view = StatusDotsView()
        let bell = StatusDotsView.iconKey(for: .done)
        view.show(.icons([count(.working, 2)], inBackground: 0), animationsEnabled: true, height: height)
        view.show(.icons([count(.working, 1), count(.done, 1)], inBackground: 0), animationsEnabled: true, height: height)
        #expect(view.iconAnimationKeys(for: bell) == ["swing"], "The first agent to finish brings in the bell")

        view.show(.icons([count(.done, 1)], inBackground: 0), animationsEnabled: true, height: height)
        view.show(.icons([count(.done, 2)], inBackground: 0), animationsEnabled: true, height: height)
        #expect(view.iconAnimationKeys(for: bell).contains("swing"))
        #expect(view.countTexts == ["2"])
    }

    @Test func iconsShowATimerForBackgroundJobsAfterWorking() {
        let view = StatusDotsView()
        view.show(.icons([count(.working, 2), count(.done, 3)], inBackground: 1), animationsEnabled: true, height: height)

        #expect(view.shownKeys == [StatusDotsView.iconKey(for: .working), StatusDotsView.iconBackgroundKey, StatusDotsView.iconKey(for: .done)])
        #expect(view.iconSymbol(for: StatusDotsView.iconBackgroundKey) == "timer")
        #expect(view.countTexts == ["2", "1", "3"])
        #expect(view.iconAnimationKeys(for: StatusDotsView.iconBackgroundKey) == ["breathing"])
        #expect(!view.showsJobRing(for: StatusDotsView.iconBackgroundKey), "The timer stands in for the ring")
    }

    @Test func iconsStayStillWhenAnimationIsOff() {
        let view = StatusDotsView()
        view.show(.icons([count(.blocked, 1), count(.working, 1)], inBackground: 1), animationsEnabled: false, height: height)
        view.show(.icons([count(.blocked, 1), count(.done, 1)], inBackground: 1), animationsEnabled: false, height: height)

        for key in view.shownKeys {
            #expect(view.iconAnimationKeys(for: key).isEmpty)
        }
    }

    @Test func oneIconPerAgentInTheGivenOrder() {
        let view = StatusDotsView()
        view.show(.agentIcons([pane("a", .working), pane("b", .blocked), pane("c", .idle, jobs: true), pane("d", .done, jobs: true)]), animationsEnabled: true, height: height)

        let keys = ["a", "b", "c", "d"].map(StatusDotsView.agentIconKey(for:))
        #expect(view.shownKeys == keys)
        #expect(keys.map { view.iconSymbol(for: $0) } == ["frying.pan.fill", "hand.raised.fill", "timer", "bell.fill"],
                "An idle agent with background jobs shows the timer; a done one keeps its bell")
        #expect(view.countTexts.isEmpty, "No numbers")
        #expect(keys.allSatisfy { !view.showsDot(for: $0) && !view.showsJobRing(for: $0) })
        #expect(view.iconAnimationKeys(for: keys[0]) == ["breathing"])
        #expect(view.iconAnimationKeys(for: keys[1]) == ["wave"])
        #expect(view.iconAnimationKeys(for: keys[2]) == ["breathing"], "The timer breathes")
        #expect(view.iconAnimationKeys(for: keys[3]).isEmpty, "The bell hangs still, even with background jobs")
    }

    @Test func anAgentsIconCrossfadesWhenItChangesStateAndTheBellRingsWhenItFinishes() {
        let view = StatusDotsView()
        let key = StatusDotsView.agentIconKey(for: "a")
        view.show(.agentIcons([pane("a", .working)]), animationsEnabled: true, height: height)
        #expect(view.iconAnimationKeys(for: key) == ["breathing"], "The first show doesn't crossfade")

        view.show(.agentIcons([pane("a", .done)]), animationsEnabled: true, height: height)
        #expect(view.iconSymbol(for: key) == "bell.fill")
        #expect(view.iconAnimationKeys(for: key) == [kCATransition, "swing"])
        #expect(!view.showsDot(for: key), "No dot fades in under the icon")
        #expect(view.dotAnimationKeys(for: key).isEmpty)
    }

    @Test func aNewlyDetectedAgentsBellDoesNotRing() {
        let view = StatusDotsView()
        view.show(.agentIcons([pane("a", .working)]), animationsEnabled: true, height: height)
        view.show(.agentIcons([pane("a", .working), pane("b", .done)]), animationsEnabled: true, height: height)

        #expect(view.iconAnimationKeys(for: StatusDotsView.agentIconKey(for: "b")).isEmpty)
    }

    private func pane(_ id: String, _ status: AgentStatus, jobs: Bool = false) -> PaneStatus {
        PaneStatus(paneId: id, status: status, hasBackgroundJobs: jobs)
    }

    private func count(_ status: AgentStatus, _ count: Int) -> StatusCount {
        StatusCount(status: status, count: count)
    }
}
