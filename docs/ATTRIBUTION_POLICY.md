# NoWaste: AI role and Creative Director attribution

**Effective upon adoption:** Begin every new AI-entered submission with its functional agent role in square brackets. Begin every action personally taken by the Creative Director with a literal asterisk (*).

## Prefix registry

| Origin | Prefix | Examples of work |
| --- | --- | --- |
| Art agent | [Art] | 3D models, materials, rigs |
| Development agent | [Dev] | Godot scripts, world engineering, integration |
| Quality assurance agent | [QA] | Tests, defect reports, playtest evidence |
| Design agent | [Design] | Game mechanics, art direction, balancing |
| Project Manager (Codex) | [Project Manager] | Technical planning, delegation, Dev integration readiness |
| Research agent | [Research] | References, licensing, design research |
| Audio agent | [Audio] | Sound effects and music production |
| Cinematic agent | [Cinematic] | Cutscenes, camera and animation reference |
| Release agent | [Release] | Release preparation and package verification |
| Security agent | [Security] | Security, dependency and workflow controls |
| Creative Director (human) | * | Personal feedback, approvals, decisions, merges |

## Every submission starts with its identifying prefix

- AI PR title: [Dev] Fix blocked pedestrian crossing
- AI issue title: [Art] Build RECLAIM-01 recycler
- AI commit subject: [QA] Add route regression tests
- AI PR/issue comment: [Project Manager] Blocked pending visual review
- AI status, review or report: [Design] Recommended a smaller HUD
- Personal owner decision: * Approved RECLAIM-01 for integration
- Personal release decision: * Approved staging candidate for production

This is a **role attribution convention**: Github may show the same account for a connected AI tool and the human. The prefix identifies which role generated the contribution, not a verified separate GitHub identity.

### Important rules
- AI agents NEVER use the asterisk to mark their own actions. Agents may report owner requests under their own role, but must not fabricate owner approval.
- Only a personal human action or decision gets the star. Do not retroactively label AI work as a user action, even if done at the user's direction.
- Use the single primary responsible role. Do not use a vague [AI] label or combine several role labels at the start.
- Apply this to all NEW PRs, issues, commit subjects, comments, review summaries and project updates. Historical commits and authentic user entries retain their original authorship.
- [Project Manager] replaces [Producer] for new project-management submissions. Preserve historical [Producer] titles, commits, comments and reports as recorded. The title checker uses the current registry when an open PR is checked again.
- For GitHub Markdown comments, type an escaped star (backslash then asterisk) to display an actual leading star instead of a bullet; use a plain asterisk followed by a space for issue/PR titles and commit subjects.

## Automation scope

The Attribution Policy workflow validates new and edited pull-request **titles** for an approved [Role] tag or the owner's star. Other submission surfaces use project instructions and human review; we cannot accurately distinguish human and AI authors when automation uses the owner's GitHub account. The title check verifies grammar only, not true author identity.

Role conventions apply consistently in DEV, STAGING, and PRODUCTION. See the review-ownership and environment documents.
