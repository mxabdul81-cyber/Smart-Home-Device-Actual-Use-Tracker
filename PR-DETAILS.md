# Track real smart-home behavior

This pull request introduces two Clarity contracts that measure how people actually interact with their smart-home devices.

## What this PR changes

- Adds `voice-command-frustration-threshold` contract for tracking repeated voice commands per session.
- Adds `app-vs-physical-button-laziness-tipping-point` contract for comparing app taps vs physical button presses.
- Updates Clarinet configuration to register both contracts.

## Contract behavior

### voice-command-frustration-threshold

- Users can start a frustration session, increment the repeat counter, and end the session.
- Each completed session records a final "frustration threshold" for the user.
- Per-user stats include:
  - Last recorded threshold.
  - Number of completed sessions.
  - Sum of thresholds across all sessions.
- Global stats aggregate total sessions and total summed thresholds.

### app-vs-physical-button-laziness-tipping-point

- Tracks per-user counters for:
  - App-based device interactions.
  - Physical button or switch interactions.
- Tracks global totals across all users for both interaction types.
- Exposes a simple per-user laziness score based on the ratio of app to total interactions.
- Provides a read-only view of whether a user tends to favor app usage or physical buttons.

## Notes

- No cross-contract calls or traits are used; each contract is fully self-contained.
- Contracts are written in straightforward Clarity, focusing on clarity and correctness over complexity.
- `clarinet check` passes for all contracts in this project.

## Testing and verification

- Run `clarinet check` to verify that all contracts compile and type-check.
- Optionally, add or extend TypeScript tests under the `tests/` directory for more behavioral coverage.
