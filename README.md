# TokenHound

**Track every token.**

TokenHound is a native iOS application and interactive
home screen widget designed to monitor AI usage across
OpenAI and Claude through a private, self-hosted backend.

Built as a personal project to make AI consumption,
subscription limits, and historical usage easier to
understand from a single dashboard.

## Features

- OpenAI and Claude Code usage integration
- Five-hour and weekly subscription limit monitoring
- Historical token consumption analytics
- Interactive charts with selectable date ranges
- Provider-specific usage breakdowns
- Usage streaks and personal records
- Customizable iOS home screen widgets
- On-demand data synchronization
- Usage threshold notifications
- Offline data caching
- Secure private networking

## Technology Stack

| Technology | Purpose |
|---|---|
| Swift | Native iOS development |
| SwiftUI | Application interface |
| Swift Charts | Interactive analytics |
| WidgetKit | Home screen widgets |
| App Intents | Interactive widget actions |
| Python | Backend and data collection |
| JSON-RPC | Codex communication |
| REST API | Client-server communication |
| Keychain | Secure credential storage |
| Tailscale | Private networking |
| TLS | Encrypted data transport |
| launchd | Scheduled macOS background services |

## Architecture

```mermaid
flowchart TD
    A[OpenAI Codex CLI] --> C[Python Collector]
    B[Claude Code Local Usage] --> C
    C --> D[Sanitized JSON Snapshot]
    D --> E[Authenticated HTTPS Server]
    E --> F[Private Tailscale Network]
    F --> G[iOS Application]
    F --> H[WidgetKit Extension]
    G --> I[Offline Cache]
    G --> J[Usage Notifications]
    H --> E
```

The backend collects usage statistics from Codex and
locally available Claude Code records. Sanitized usage
snapshots are served through authenticated HTTPS endpoints
over a private Tailscale connection.

The iOS application presents the collected statistics
through a native SwiftUI interface and interactive widgets.

## Application Interface

TokenHound includes four dedicated screens:

- **Overview:** Combined token usage and provider summaries.
- **Analytics:** Historical charts, filters, and personal records.
- **Limits:** Subscription usage and reset countdowns.
- **Settings:** Authentication, notifications, and privacy.

## Home Screen Widgets

TokenHound supports multiple widget configurations:

- Combined AI usage dashboard
- OpenAI usage monitor
- Claude usage monitor
- Subscription limit monitor

Interactive refresh buttons request new data collection
without requiring the main application to be opened.

## Security and Privacy

TokenHound was designed to minimize unnecessary exposure
of personal account information.

- Private Tailscale network binding
- HTTPS certificate verification
- Bearer token authentication
- iOS Keychain credential storage
- Restricted local file permissions
- Sanitized usage snapshots
- Atomic data replacement
- Concurrent collector protection
- Manual refresh rate limiting

Personal usage history, credentials, private keys,
and device-specific configuration are excluded
from this repository.

## Project Structure

    TokenHound/
    ├── backend/
    │   ├── collect_usage.py
    │   ├── collect_claude.py
    │   ├── claude_limits.py
    │   └── usage_server.py
    ├── ios/
    │   ├── AIUsageWidget/
    │   └── UsageWidgetExtension/
    ├── docs/
    ├── screenshots/
    ├── scripts/
    ├── .gitignore
    └── README.md

## Development Goals

This project explores:

- Native mobile application development
- Backend and frontend integration
- API communication and authentication
- Data visualization and analytics
- Secure networking
- Concurrent process management
- Background services
- Privacy-conscious software design

## Current Limitations

- Fresh data collection requires an active Mac backend.
- Claude statistics reflect available local Claude Code history.
- Claude subscription limits update during supported
  Claude Code activity.
- Token accounting may differ between providers.
- Automatic widget updates depend on iOS scheduling.
- Notifications are evaluated during supported refresh events.
- Free Apple developer signing requires periodic renewal.
- Demo mode runs independently without a backend.
- Live usage requires personal backend configuration.

## Disclaimer

TokenHound is an independent personal software project.
It is not affiliated with OpenAI, Anthropic, or Apple.


## Product Showcase

All screenshots below use fictional demonstration data.

<p align="center">
  <img src="screenshots/overview.png" width="30%">
  <img src="screenshots/analytics.png" width="30%">
  <img src="screenshots/limits.png" width="30%">
</p>

<p align="center">
  <img src="screenshots/insights.png" width="30%">
  <img src="screenshots/settings.png" width="30%">
  <img src="screenshots/widgets.png" width="30%">
</p>

## Quick Start — Demo Mode

The portfolio edition includes a standalone demo
that requires no AI accounts, backend server,
credentials or paid services.

1. Clone or download this repository.
2. Open ios/AIUsageWidget.xcodeproj in Xcode 27.2
   or a compatible newer version.
3. Install a compatible iOS simulator runtime.
4. Select an iPhone simulator.
5. Build and run the application.

Demo Mode is enabled by default.

All displayed usage statistics are fictional.
Subscription countdowns and historical usage
are generated locally for demonstration purposes.

Live account integration requires separate
backend, certificate and network configuration.

