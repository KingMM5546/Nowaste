# Who reviews PRs?

The user is Creative Director + Release Owner, **not the default line-by-line code reviewer**.

| Change | Engineering/QA | User |
| --- | --- | --- |
| Small nonvisual fix/refactor/docs | Independent Codex review + CI | Usually FYI |
| New prop, hands, lighting, HUD or animation | CI + real Godot images | Quality approval |
| Core mechanics, economy, progression | CI + playtest evidence | Design and feel approval |
| dev → staging | CI + real Windows candidate and QA | Release candidate decision |
| staging → main | CI + same SHA build + zero blockers | Final go/no-go |
| Public tag/release | Verified main-based Windows package | Public release signoff |

GitHub does not permit self-approval of a PR. The owner can inspect, comment, and merge where protections permit.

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
