struct OnboardingPresentationPolicy {
    var isOnboardingActive = false

    func canPresent(screenUnavailable: Bool) -> Bool {
        !isOnboardingActive && !screenUnavailable
    }

    func showsStatusItem(preference: Bool, hasNotch: Bool) -> Bool {
        !isOnboardingActive && (preference || !hasNotch)
    }
}
