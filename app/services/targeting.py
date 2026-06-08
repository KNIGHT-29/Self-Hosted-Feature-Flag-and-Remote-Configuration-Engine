import hashlib


def get_rollout_bucket(
    user_id: str,
    feature_key: str
) -> int:

    key = f"{user_id}:{feature_key}"

    hash_value = hashlib.md5(
        key.encode()
    ).hexdigest()

    return int(hash_value, 16) % 100

def evaluate_rule(
    rule,
    client
):

    if rule.rule_type == "all_users":
        return True

    if rule.rule_type == "beta_users":
        return client.user_type == "beta"

    if rule.rule_type == "platform":
        return (
            client.platform ==
            rule.rule_value
        )

    if rule.rule_type == "country":
        return (
            client.country ==
            rule.rule_value
        )

    if rule.rule_type == "percentage":

        bucket = get_rollout_bucket(
            client.user_id,
            rule.feature_key
        )

        return (
            bucket <
            rule.rollout_percentage
        )

    return False