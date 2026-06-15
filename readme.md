# Feature Flag & Remote Configuration Engine

A self-hosted **Feature Flag** and **Remote Configuration** platform built using **FastAPI**, **SQLite**, **WebSockets**, **Flutter**, and a **Python Terminal Dashboard**.

This project enables developers to control application behavior dynamically without redeploying applications. Features can be enabled/disabled in real time, configuration values can be updated remotely, and connected clients automatically receive updates through WebSockets.

##  Features

###  Feature Flags

- Create, update, delete, and list feature flags
- Enable or disable features instantly
- Toggle feature states from the Flutter dashboard
- Resolve feature states for specific users
- Real-time synchronization across clients

### Remote Configuration

- Create, update, delete, and list configuration values
- Store runtime settings without application redeployment
- Support multiple value types
- Centralized configuration management

### Resolution Engine

- Resolve feature states per user
- User-specific feature evaluation
- Rule-driven architecture
- Easily extendable for targeting and rollout strategies

### Real-Time Updates

- WebSocket-based communication
- Automatic dashboard refresh
- Live backend status monitoring
- Instant propagation of changes

### Flutter Dashboard

- Modern Material 3 UI
- Live metrics dashboard
- Feature flag search
- Interactive toggle switches
- Remote configuration viewer
- Backend connection monitoring
- Last updated timestamps

### Python Terminal Dashboard

- Lightweight administration interface
- Fast backend interaction
- Real-time monitoring capabilities

#  System Architecture

```text
                      ┌────────────────────────┐
                      │ Python Terminal UI     │
                      │ (Admin Dashboard)      │
                      └────────────┬───────────┘
                                   │
                             REST / WS
                                   │
                                   ▼

┌───────────────────────────────────────────────────────┐
│                    FastAPI Backend                    │
│                                                       │
│  • Feature Flags API                                  │
│  • Remote Config API                                  │
│  • Resolution Engine                                  │
│  • WebSocket Manager                                  │
│                                                       │
└───────────────┬───────────────────────┬───────────────┘
                │                       │
                ▼                       ▼

      ┌─────────────────┐     ┌─────────────────┐
      │   SQLite DB     │     │ WebSocket Hub   │
      └─────────────────┘     └─────────────────┘
                                        ▲
                                        │
                                  Real-Time
                                    Updates
                                        │
                                        ▼

                        ┌────────────────────────┐
                        │ Flutter Dashboard      │
                        │                        │
                        │ • Feature Flags        │
                        │ • Config Viewer        │
                        │ • User Resolution      │
                        │ • Live Sync            │
                        └────────────────────────┘
```

# Tech Stack

## Backend

- FastAPI
- SQLAlchemy
- SQLite
- Pydantic
- Uvicorn
- WebSockets

## Frontend

- Flutter
- Material Design 3
- HTTP Package
- WebSocket Channel

## Terminal Interface

- Python
- Textual
- Requests

# Project Structure

```text
feature-flag-engine/
│
├── app/
│   ├── database.py
│   ├── dependencies.py
│   ├── main.py
│   │
│   ├── models/
│   │   ├── flag.py
│   │   ├── config.py
│   │   ├── rule.py
│   │   └── client.py
│   │
│   ├── schemas/
│   │   ├── flag.py
│   │   ├── config.py
│   │   └── rule.py
│   │
│   ├── routers/
│   │   ├── flags.py
│   │   ├── configs.py
│   │   ├── resolve.py
│   │   └── websocket.py
│   │
│   └── services/
│       └── resolver.py
│
├── frontend/
│   ├── api.py
│   └── app.py
│
├── feature_flag_client/
│   └── lib/
│       └── main.dart
│
├── requirements.txt
├── seed.py
└── README.md
```

# Getting Started

## 1. Clone Repository

```bash
git clone https://github.com/KNIGHT-29/Self-Hosted-Feature-Flag-and-Remote-Configuration-Engine

cd feature-flag-engine
```

## 2. Create Virtual Environment

### Windows

```powershell
python -m venv venv

.\venv\Scripts\Activate.ps1
```

### macOS / Linux

```bash
python3 -m venv venv

source venv/bin/activate
```

## 3. Install Dependencies

```bash
pip install -r requirements.txt
```

For WebSocket support:

```bash
pip install "uvicorn[standard]"
```

---

## 4. Start Backend

```bash
uvicorn app.main:app --reload
```

Backend:

```text
http://127.0.0.1:8000
```

Swagger Documentation:

```text
http://127.0.0.1:8000/docs
```

## 5. Seed Sample Data

```bash
python seed.py
```

This loads:

- Sample users
- Feature flags
- Remote configurations
- Resolution rules

## 6. Run Python Terminal Dashboard

Install dependencies:

```bash
pip install textual requests
```

Run dashboard:

```bash
python frontend/app.py
```

## 7. Run Flutter Dashboard

Move to Flutter project:

```bash
cd feature_flag_client
```

Install packages:

```bash
flutter pub get
```

Run application:

```bash
flutter run -d chrome
```

For Windows:

```bash
flutter run -d windows
```

# API Endpoints

## Feature Flags

| Method | Endpoint | Description |
|----------|----------|----------|
| GET | `/flags/` | Get all flags |
| POST | `/flags/` | Create a flag |
| GET | `/flags/{id}` | Get flag by ID |
| PATCH | `/flags/{id}` | Update flag |
| DELETE | `/flags/{id}` | Delete flag |


## Remote Configurations

| Method | Endpoint | Description |
|----------|----------|----------|
| GET | `/configs/` | Get all configs |
| POST | `/configs/` | Create config |
| GET | `/configs/{id}` | Get config by ID |
| PATCH | `/configs/{id}` | Update config |
| DELETE | `/configs/{id}` | Delete config |


## Resolution API

### Resolve all features

```http
GET /resolve/?user_id=u1
```

Example Response:

```json
{
  "user": "u1",
  "features": {
    "new_ui": true,
    "dark_mode": false,
    "beta_checkout": true
  }
}
```

## WebSocket

Connect to:

```text
ws://127.0.0.1:8000/ws
```

Used for:

- Live updates
- Automatic dashboard refresh
- Real-time synchronization

---

# Demo Workflow

### Step 1

Start the backend server.

### Step 2

Open Swagger UI:

```text
http://127.0.0.1:8000/docs
```

### Step 3

Create a few sample:

- Flags
- Configs

### Step 4

Launch Flutter Dashboard.

### Step 5

Enter:

```text
u1
```

as User ID.

### Step 6

View:

- Resolved features
- Feature flags
- Config values

### Step 7

Toggle a feature flag.

### Step 8

Observe real-time updates across the dashboard.


# Sample Feature Flags

```text
new_ui
dark_mode
beta_checkout
premium_banner
ai_recommendations
```

# Sample Configurations

```text
banner_text
theme_color
api_timeout
max_items
```

# Screenshots

## Flutter Dashboard


![Flutter Dashboard](screenshots/flutter_dashboard.png)

## Python Terminal Dashboard

![Python Dashboard](screenshots/python_dashboard.png)

## Swagger Documentation

![Swagger Docs](screenshots/swagger_docs.png)


# Demo Video link 

[![Watch Demo](https://img.shields.io/badge/▶-Watch%20Demo-blue?style=for-the-badge)](https://drive.google.com/file/d/1MzBDA1RKtFYfU7PFM25drgTDgi6jRiuL/view?usp=sharing)


# Future Improvements

- JWT Authentication
- Role-Based Access Control
- PostgreSQL Support
- Docker Deployment
- Percentage Rollouts
- User Segmentation
- Audit Logging
- Analytics Dashboard
- Multi-Environment Support
- CI/CD Pipeline
- Cloud Deployment

# Learning Outcomes

This project demonstrates:

- Backend API Development
- Database Modeling
- Feature Flag Architecture
- Remote Configuration Systems
- Real-Time Communication
- WebSocket Integration
- Flutter Frontend Development
- State Synchronization
- Full-Stack System Design

# Portfolio Value

This project showcases practical engineering skills commonly used in modern software systems:

- Dynamic Feature Management
- Runtime Configuration Control
- Client-Server Architecture
- Real-Time Systems
- Full-Stack Development
- Modern Flutter UI Design

It is suitable for showcasing in:

- Software Engineering Portfolios
- Backend Developer Applications
- Full-Stack Developer Applications
- Systems Engineering Projects

# Author

**Romit Singh 24114082** **Aditya Yadav24114007**

Built to explore Feature Flags, Remote Configuration Management, Real-Time Systems, FastAPI, and Flutter.

