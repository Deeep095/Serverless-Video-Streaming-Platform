import os
import json
import boto3
import base64
import rsa
import datetime
from botocore.exceptions import ClientError

dynamodb = boto3.resource("dynamodb")
secretsmanager = boto3.client("secretsmanager")

TABLE_NAME = os.environ["TABLE_NAME"]
CLOUDFRONT_DOMAIN = os.environ["CLOUDFRONT_DOMAIN"]
SECRET_NAME = os.environ["SECRET_NAME"]

def get_secret(secret_name):
    try:
        response = secretsmanager.get_secret_value(SecretId=secret_name)
        return json.loads(response["SecretString"])
    except ClientError as e:
        print(f"SecretsManager error: {e}")
        raise

def create_signed_url(url, key_pair_id, private_key, expiration_hours=2):
    expiration_time = int((datetime.datetime.utcnow() + datetime.timedelta(hours=expiration_hours)).timestamp())

    # Build CloudFront policy
    policy = json.dumps({
        "Statement": [{
            "Resource": url,
            "Condition": {"DateLessThan": {"AWS:EpochTime": expiration_time}}
        }]
    }).encode("utf-8")

    # Sign with RSA private key
    key = rsa.PrivateKey.load_pkcs1(private_key.encode("utf-8"))
    signature = rsa.sign(policy, key, "SHA-1")
    encoded_signature = base64.b64encode(signature).decode("utf-8")
    encoded_signature = encoded_signature.replace("+", "-").replace("=", "_").replace("/", "~")

    policy_encoded = base64.b64encode(policy).decode("utf-8")
    policy_encoded = policy_encoded.replace("+", "-").replace("=", "_").replace("/", "~")

    return f"{url}?Expires={expiration_time}&Signature={encoded_signature}&Key-Pair-Id={key_pair_id}&Policy={policy_encoded}"

def handler(event, context):
    print("Event:", json.dumps(event))
    table = dynamodb.Table(TABLE_NAME)

    detail = event.get("detail", {})
    job_status = detail.get("status")
    job_id = detail.get("jobId")

    if not job_id:
        return {"statusCode": 400, "body": "No jobId in event"}

    # Update status in DynamoDB
    table.update_item(
        Key={"VideoID": job_id},
        UpdateExpression="set #s = :s",
        ExpressionAttributeNames={"#s": "status"},
        ExpressionAttributeValues={":s": job_status}
    )

    if job_status == "COMPLETE":
        # Fetch CloudFront signing keys
        secret = get_secret(SECRET_NAME)
        key_pair_id = secret["key_pair_id"]
        private_key = secret["private_key"]

        playback_url = create_signed_url(
            f"https://{CLOUDFRONT_DOMAIN}/{job_id}/master.m3u8",
            key_pair_id,
            private_key
        )

        table.update_item(
            Key={"VideoID": job_id},
            UpdateExpression="set url = :u",
            ExpressionAttributeValues={":u": playback_url}
        )

        print(f"Generated signed URL: {playback_url}")

    return {"statusCode": 200, "body": "Status updated"}
