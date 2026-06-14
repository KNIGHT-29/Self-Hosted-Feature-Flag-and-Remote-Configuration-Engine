from app.database import SessionLocal

from app.models.client import Client
from app.models.flag import Flag
from app.models.config import Config
from app.models.rule import Rule


db = SessionLocal()

try:

    # Demo Client 1
    if not db.query(Client).filter(Client.user_id == "u1").first():
        db.add(
            Client(
                user_id="u1",
                user_type="beta",
                platform="android",
                country="IN"
            )
        )

    # Demo Client 2
    if not db.query(Client).filter(Client.user_id == "u2").first():
        db.add(
            Client(
                user_id="u2",
                user_type="normal",
                platform="ios",
                country="US"
            )
        )

    # Demo Flag
    if not db.query(Flag).filter(Flag.key == "new_ui").first():
        db.add(
            Flag(
                key="new_ui",
                description="Enable new UI",
                enabled=True
            )
        )

    # Demo Config
    if not db.query(Config).filter(
        Config.key == "welcome_message"
    ).first():
        db.add(
            Config(
                key="welcome_message",
                value="Welcome Beta User",
                value_type="string",
                description="Landing page greeting"
            )
        )

    # Demo Rule
    existing_rule = db.query(Rule).filter(
        Rule.feature_key == "new_ui"
    ).first()

    if not existing_rule:
        db.add(
            Rule(
                feature_key="new_ui",
                rule_type="beta_users",
                rule_value=None,
                rollout_percentage=100
            )
        )

    db.commit()

    print("✅ Demo data inserted successfully")

except Exception as e:
    db.rollback()
    print("❌ Error:", e)

finally:
    db.close()