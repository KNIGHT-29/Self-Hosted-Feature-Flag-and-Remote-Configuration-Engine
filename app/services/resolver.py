from app.models.rule import Rule
from app.models.flag import Flag

from app.services.targeting import (
    evaluate_rule
)


def resolve_feature(
    feature_key,
    client,
    db
):

    flag = db.query(Flag).filter(
        Flag.key == feature_key
    ).first()

    if not flag:
        return False

    if not flag.enabled:
        return False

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