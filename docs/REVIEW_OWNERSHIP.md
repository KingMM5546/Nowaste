# Who reviews PRs?

The user is Creative Director + Release Owner, **not the default line-by-line code reviewer**.

| Change | Engineering/QA | User |
| --- | --- | --- |
| Small nonvisual fix/refactor/docs into dev | Responsible agent + CI, guarded agent merge | FYI (no routine merge click) |
| New prop, hands, lighting, HUD or animation into dev | Agent checks + actual Godot images and CI, guarded Dev merge | Review the **combined Dev build** and decide acceptance for Staging |
| Core mechanics, economy, progression into dev | Agent checks + test evidence, guarded Dev merge | Design/feel approval **before Staging**, not every PR |
| dev → staging | CI + tested Windows Dev build, candidate QA | **Only owner decides and merges** |
| staging → main | CI + same candidate and zero blockers | **Only owner decides and merges** |
| Public tag/release | Verified main-based Windows package | **Only owner decides and publishes** |

GitHub does not permit an author to approve their own PR review. **Dev agent merges do not rely on a fake approval:** they depend on the separate CI/guard conditions in [DEV_AUTOMERGE.md](DEV_AUTOMERGE.md). Owner release promotion remains mandatory. Governance/security files need separate owner review, even for dev.

## Promotion PR acceptance template
~~~text
Source branch -> target branch:
Exact commit SHA and Godot engine:
CI check links and outcomes:
Real Windows build and playtest evidence:
Day/night game screenshots if visual:
Blocking defects (must be zero):
Known acceptable defects:
Creative director decision: APPROVE / REJECT
~~~


## AI contribution vs Creative Director action
All new AI-generated contributions start with the responsible role, e.g. [Dev] Implemented route repair or [Art] Submitted recycler model. Direct personal approval, guidance and decisions start with a literal asterisk, e.g. * Approved for staging. An agent must not write an asterisk to impersonate the owner. See docs/ATTRIBUTION_POLICY.md.
