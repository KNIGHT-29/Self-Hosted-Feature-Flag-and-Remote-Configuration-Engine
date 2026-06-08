from app.models.rule import Rule

from app.services.targeting import (
    evaluate_rule
)


def resolve_feature(
    feature_key,
    client,
    db
):

    rules = db.query(Rule).filter(
        Rule.feature_key == feature_key
    ).all()

    if not rules:
        return True

    for rule in rules:

        if evaluate_rule(
            rule,
            client
        ):
            return True

    return False