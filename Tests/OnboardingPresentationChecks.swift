@main struct OnboardingPresentationChecks {
    static func main() {
        var policy = OnboardingPresentationPolicy()
        policy.isOnboardingActive = true
        for hasNotch in [false, true] {
            for preference in [false, true] {
                precondition(!policy.showsStatusItem(preference: preference, hasNotch: hasNotch))
            }
        }
        precondition(!policy.canPresent(screenUnavailable: false))
        precondition(!policy.canPresent(screenUnavailable: true))

        policy.isOnboardingActive = false
        precondition(policy.showsStatusItem(preference: true, hasNotch: true))
        precondition(!policy.showsStatusItem(preference: false, hasNotch: true))
        precondition(policy.showsStatusItem(preference: false, hasNotch: false))
        precondition(policy.canPresent(screenUnavailable: false))
        precondition(!policy.canPresent(screenUnavailable: true))
        print("PASS: onboarding presentation gate and status item preference restored on dismissal")
    }
}
