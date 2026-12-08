import Foundation

/// Each job mode carries its own application variant and speaking policies.
public struct InterviewJobProfile {
    public let title: String
    public let contextTitle: String
    public let summary: String
    public let role: String
    public let candidate: String
    public let instructions: String
    public let rolePolicy: String
    public let experiencePolicy: String
}

public extension AnswerMode {
    var isJobInterview: Bool { jobProfile != nil }

    var jobProfile: InterviewJobProfile? {
        switch self {
        case .digitalExtremes:
            return InterviewJobProfile(
                title: "Purolator Governance", contextTitle: "Purolator application context",
                summary: "Uses the supplied Data & AI Governance resume variant. Social Dojo leads for governance and AI inventories; RZ Artistry supports glossary and reconciliation questions; ReMotion and Hypixel support SQL and data flows.",
                role: DigitalExtremesProfile.role, candidate: DigitalExtremesProfile.candidate,
                instructions: DigitalExtremesProfile.instructions,
                rolePolicy: DigitalExtremesProfile.rolePolicy,
                experiencePolicy: DigitalExtremesProfile.experiencePolicy)
        case .ontarioHealth:
            return InterviewJobProfile(
                title: "Ontario Health SWE", contextTitle: "Ontario Health application context",
                summary: "Uses the supplied software-engineering resume variant. RZ Artistry leads for applications and requirements; Social Dojo supports testing, CI, troubleshooting and feedback; ReMotion supports teamwork and technical design. SDLC, Agile, runbooks and release support follow the posting.",
                role: OntarioHealthProfile.role, candidate: OntarioHealthProfile.candidate,
                instructions: OntarioHealthProfile.instructions,
                rolePolicy: OntarioHealthProfile.rolePolicy,
                experiencePolicy: OntarioHealthProfile.experiencePolicy)
        case .cheritonITAssets:
            return InterviewJobProfile(
                title: "Cheriton IT Assets", contextTitle: "Cheriton application context",
                summary: "Uses the supplied Cheriton IT asset management application. Social Dojo leads for SQL/Power BI reconciliation, GLPI, Jira, Confluence and training; RZ Artistry supports Excel checks and Microsoft 365 guides. Covers inventory rollout, post-launch support and pre-term course software confirmation.",
                role: CheritonITAssetsProfile.role, candidate: CheritonITAssetsProfile.candidate,
                instructions: CheritonITAssetsProfile.instructions,
                rolePolicy: CheritonITAssetsProfile.rolePolicy,
                experiencePolicy: CheritonITAssetsProfile.experiencePolicy)
        case .propelHoldings:
            return InterviewJobProfile(
                title: "Propel Data Science", contextTitle: "Propel application context",
                summary: "Propel Data Science Co-op: Python/pandas, ML baselines, leakage, A/B testing, Naive Bayes, SQL and data pipelines. Includes the supplied rehearsal answers and keeps unsupported Spark, experiment and deployment details conditional.",
                role: PropelHoldingsProfile.role, candidate: PropelHoldingsProfile.candidate,
                instructions: PropelHoldingsProfile.instructions,
                rolePolicy: PropelHoldingsProfile.rolePolicy,
                experiencePolicy: PropelHoldingsProfile.experiencePolicy)
        default:
            return nil
        }
    }
}
