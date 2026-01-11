# Smart-Home-Device-Actual-Use-Tracker

Smart-Home-Device-Actual-Use-Tracker is a Clarity smart contract project that measures how people *actually* use smart-home devices compared to their original automation plans.

The system focuses on two behavioral questions:

1. **Voice Command Frustration** – How many times does someone repeat a voice command ("Alexa, ALEXA, ALEXA!") before giving up?
2. **App vs Physical Button Laziness** – When does opening the smart-home app feel harder than walking over and pressing the physical switch?

## Contracts

This project contains two independent Clarity contracts, with no cross-contract calls or traits:

### 1. `voice-command-frustration-threshold`

Tracks repeated voice commands per user session.

**Core ideas:**
- A **session** models one attempt to use a voice assistant.
- Each repeated command increases a per-session counter.
- Ending a session records the final "frustration threshold" for that attempt.

**Example workflow:**
1. Start a new frustration session.
2. For each repeated "Alexa" attempt, increment the count.
3. When the user gives up or the device finally responds, end the session and store the count.

The contract maintains:
- Per-user history of last threshold and number of sessions.
- Global aggregates: total sessions and total summed threshold values.

### 2. `app-vs-physical-button-laziness-tipping-point`

Compares how often a user controls devices via app taps versus physical button presses.

**Core ideas:**
- Track two counters per user:
  - App interactions
  - Physical button interactions
- Track global totals across all users.
- Provide simple ratios that hint at a user’s laziness/tipping behavior.

**Example workflow:**
- When a device is controlled from the app, increment the app counter.
- When the device is toggled using a physical switch, increment the physical counter.

## Design principles

- **No cross-contract calls** – Contracts are completely independent.
- **Simple, explicit state** – Per-user and global statistics are stored in straightforward maps and variables.
- **Clean Clarity** – Only standard Clarity data types and functions are used to keep the implementation easy to read and extend.

## Development

This project was initialized with:

```bash
clarinet new Smart-Home-Device-Actual-Use-Tracker
```

### Key files

- `Clarinet.toml` – Clarinet project configuration.
- `contracts/` – Clarity contract source files (`.clar`).
- `tests/` – Test files for the contracts.
- `package.json` – Node tooling configuration for Clarinet tests.

### Useful commands

- `clarinet check` – Validate all contracts for syntax and type errors.
- `clarinet console` – Interactively call contract functions in a local sandbox.

## Future extensions

- Track device categories (lights, speakers, thermostats, etc.).
- Add per-device statistics for more detailed behavior analysis.
- Provide summary views (e.g. median frustration thresholds, per-user laziness scores).
