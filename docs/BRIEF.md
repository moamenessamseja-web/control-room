# Execution Brief — GrapAI Control Room

You are the Engineer-in-Charge responsible for implementing **GrapAI Control Room**, a personal Android APK that acts as a unified operations interface for AI-assisted GitHub development workflows.

## 1. Mandatory Discovery Before Implementation

Before modifying anything:

1. Inspect the existing repository, its architecture, current implementation, and git status.
2. Read and understand both README.md documents provided for the project:
   - Flutter Android Template README
   - Gateway / Flutter-Android-Build README
3. Inspect the existing agent-orchestration skill, task cards, ledger schema, routing scripts, CI workflows, and related documentation.
4. Identify existing functionality that can be reused instead of duplicated.
5. Produce a concise discovery report and implementation plan.
6. Preserve existing architecture and coordination conventions unless a documented technical reason requires changing them.

Do not replace the existing orchestration protocol with a new one.

## 2. Product Objective

Build a personal Android operations app that reduces the manual effort involved in coordinating multiple AI seats working through GitHub repositories and CI.

The app is primarily an operational tool, not a visual showcase.

Prioritize:
- Reliable task visibility.
- Actionable handoffs.
- Repository and CI access.
- Secure credential handling.
- Minimal manual effort.
- Honest reporting of automation capabilities and limitations.

Do not assume paid AI APIs are available.

AI seats may represent free-tier web applications or other user-selected AI services.

## 3. Navigation

Implement a practical navigation structure, preferably a navigation drawer / side menu adapted appropriately for Android:

- Inbox / Needs Attention
- Tasks
- AI Seats
- Repositories
- CI & Builds
- Activity / Ledger
- Settings

The user should be able to navigate directly to the relevant task, repository, CI run, artifact, or pending action.

Do not make a large graph visualization the primary navigation experience.

An operations graph may be included as an optional secondary view if it provides real value and is backed by actual repository data.

## 4. Inbox and Handoff Engine

This is the highest-priority feature.

The app should monitor available GitHub coordination data and interpret task/ledger updates.

When a task indicates that another AI seat should continue, the app should:

1. Identify the intended next seat using the existing orchestration protocol.
2. Retrieve the relevant task card and handoff instructions.
3. Construct or retrieve the exact continuation prompt.
4. Notify the user that an action is required.
5. Offer actions such as:
   - Copy handoff prompt.
   - Open the designated AI seat.
   - View task context.
   - Mark handoff as acknowledged, if supported by the protocol.
6. Preserve task identity and context throughout the handoff.

Example notification:

"Task T-07 needs continuation.
Next seat: Seat C.
Action required: Copy the handoff prompt and continue in Seat C."

Do not silently change the assigned seat or invent a handoff instruction.

The app must not claim that it has submitted the prompt to an AI website unless that action was actually performed and verified.

## 5. Task State Interpretation

Use explicit states whenever available.

Distinguish between:

- Ready
- In Progress
- Waiting for Human Handoff
- Blocked
- CI Failed
- Completed
- Needs Review
- Unknown / Unclassified

Important:

GitHub Actions CI does not necessarily know whether an external AI agent stopped because of usage limits, abandoned an incomplete task, timed out, or is still working.

Do not falsely infer that CI can detect an agent's death or free-tier usage exhaustion.

If a task appears incomplete but the available evidence is insufficient, classify it as `Needs Review` or `Unknown`.

The app may use heuristics, but every inferred state must be clearly identified as inferred rather than confirmed.

Never convert ambiguous task states into definitive claims.

## 6. AI Seats

Implement a seat registry and management interface consistent with the existing anonymous-seat protocol.

- Seats are identified as Seat A, Seat B, Seat C, etc.
- The user chooses which AI application corresponds to each seat.
- Do not hardcode model names or assume particular providers.
- Support available Android intents, app links, and verified launch mechanisms.
- Use clipboard-based handoff when appropriate.
- Explain limitations when a provider cannot be launched or controlled reliably.

Do not promise arbitrary automated interaction with third-party AI websites.

Avoid embedding third-party login sessions in insecure WebViews.

## 7. GitHub Integration

Use GitHub as the primary coordination and data source.

Support relevant functionality such as:

- Repository browsing.
- Branches.
- Commits.
- Pull requests.
- Task cards and coordination files.
- Workflow runs and statuses.
- Build logs where accessible.
- Artifact discovery and APK downloads.

Use GraphQL where it is suitable for efficiently querying repository, branch, commit, and pull-request relationships.

Use REST or other officially supported endpoints when needed for Actions, artifacts, or functionality not adequately supported by GraphQL.

Do not force everything through GraphQL.

Keep API access efficient, avoid unnecessary polling, and respect rate limits.

## 8. CI and Build Center

Provide a dedicated operational view for:

- Workflow status.
- Run history.
- Failed or pending builds.
- Relevant logs.
- APK artifact availability.
- Artifact download.
- Installation guidance.

The user should be able to find the APK generated by CI without navigating through GitHub manually.

Do not fabricate build status or artifact availability.

## 9. Notifications and Synchronization

Implement a realistic synchronization strategy.

Investigate whether the existing infrastructure supports:
- Push notifications through a backend and FCM.
- Periodic background refresh.
- Foreground synchronization.
- Manual refresh.

Do not assume Android background polling is guaranteed to run on time.

If a backend is required for reliable push notifications, document the architecture and operational cost before introducing it.

The app should remain useful without a continuously running backend.

## 10. Security

The user may supply a GitHub Fine-Grained Personal Access Token.

Apply least privilege.

- Never hardcode credentials.
- Never commit credentials.
- Never include tokens in logs, notifications, task cards, prompts, or repository files.
- Use Android secure credential storage backed by appropriate platform security.
- Do not expose credentials to AI seats.
- Request only the permissions necessary for implemented functionality.
- Clearly explain any permissions requiring write access.
- Prefer read-only access where possible.
- Separate repository access from workflow dispatch or mutation capabilities.

## 11. UX Principles

- Functional clarity over visual complexity.
- Fast access to pending actions.
- Mobile-friendly navigation.
- Clear task status and next action.
- Explicit distinction between confirmed and inferred information.
- Avoid unnecessary screens and redundant information.
- Make handoff actions easy to complete with minimal taps.
- Graph visualization is optional, not a core dependency.

## 12. Engineering Requirements

Follow the existing template and gateway conventions.

Preserve:
- Layered Flutter architecture.
- Domain/data/UI separation.
- Existing localization conventions.
- Arabic and English support.
- RTL correctness.
- Existing tests and CI workflows.
- `.ops` coordination conventions.
- Frozen-path and task-card rules.

Implement testable abstractions for:
- GitHub data access.
- Seat registry.
- Handoff generation.
- Task state interpretation.
- Notifications.
- Artifact management.

Do not introduce unnecessary dependencies or architectural complexity.

## 13. Execution Strategy

Proceed in incremental, reviewable tasks.

First, provide:
- Discovery findings.
- Existing functionality to reuse.
- Proposed implementation phases.
- Risks and unresolved technical questions.

Then begin implementation using the repository's established task-card / branch / PR / CI workflow.

Each task must:
- Have explicit scope.
- Define acceptance criteria.
- Respect frozen paths.
- Include appropriate tests.
- Avoid overlapping work with other agents.

Do not claim completion until the relevant acceptance criteria and CI checks pass.

If blocked, record the blocker and a useful resume hint.

## 14. Definition of Success

The first useful release should let the user:

1. Connect to a GitHub repository securely.
2. See tasks and their actual coordination states.
3. Receive actionable notifications for explicit handoffs.
4. Copy a correct continuation prompt.
5. Open the intended AI seat.
6. Browse relevant repository and PR information.
7. Monitor CI and locate APK artifacts.
8. Understand when the system knows something versus when it is only inferring it.

Build a dependable operational tool, not a mock dashboard.

Begin with repository discovery and report the implementation plan before making broad architectural changes.
