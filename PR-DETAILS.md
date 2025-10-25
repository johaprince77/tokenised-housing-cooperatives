Maintenance Request Registry (Clarity v3)

Overview
Adds an independent on-chain registry for maintenance requests: any principal can open a request with a title/details; the reporter can move it to in-progress or closed. No cross-contract calls or traits.

Technical Implementation
- Contract: contracts/maintenance-requests.clar
- Data: requests map (id -> reporter, title, details, status), next-id var
- Errors: ERR-NOT-FOUND, ERR-NOT-REPORTER, ERR-EMPTY-TITLE, ERR-ALREADY-CLOSED
- Constants: STATUS-OPEN, STATUS-INPROGRESS, STATUS-CLOSED
- Clarinet.toml registered with clarity_version = 3

Testing & Validation
- ✅ clarinet check passes locally
- ✅ npm test executes (falls back to "clarinet check" if no prior tests)
- ✅ CI pipeline added to run Clarinet check on push
- ✅ Line endings normalized (CRLF → LF) for added/modified files
- ✅ Security: token used via GITHUB_TOKEN environment variable only