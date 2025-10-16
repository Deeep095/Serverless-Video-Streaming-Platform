
import os
import json
import boto3
import uuid
from datetime import datetime

dynamodb = boto3.resource("dynamodb")
mediaconvert = boto3.client("mediaconvert", region_name=os.environ["AWS_REGION"])

TABLE_NAME = os.environ["TABLE_NAME"]
OUTPUT_BUCKET = os.environ["OUTPUT_BUCKET"]
MEDIACONVERT_ROLE = os.environ["MEDIACONVERT_ROLE"]

def handler(event, context):
    print("Event:", json.dumps(event))
    table = dynamodb.Table(TABLE_NAME)

    for record in event.get("Records", []):
        s3_info = record["s3"]
        bucket = s3_info["bucket"]["name"]
        object_key = s3_info["object"]["key"]

        video_id = str(uuid.uuid4())
        print(f"Processing video upload: s3://{bucket}/{object_key}, video_id={video_id}")

        job_settings = {
            "Role": MEDIACONVERT_ROLE,
            "Settings": {
                "Inputs": [{"FileInput": f"s3://{bucket}/{object_key}"}],
                "OutputGroups": [{
                    "Name": "HLS",
                    "OutputGroupSettings": {
                        "Type": "HLS_GROUP_SETTINGS",
                        "HlsGroupSettings": {
                            "Destination": f"s3://{OUTPUT_BUCKET}/{video_id}/",
                            "SegmentLength": 5,
                        }
                    },
                    "Outputs": [
                        {
                            "Preset": "System-Ott_Hls_Ts_Avc_Aac_16x9_1280x720p_30Hz_5.0Mbps",
                            "NameModifier": "_720p"
                        },
                        {
                            "Preset": "System-Ott_Hls_Ts_Avc_Aac_16x9_854x480p_30Hz_2.5Mbps",
                            "NameModifier": "_480p"
                        },
                        {
                            "Preset": "System-Ott_Hls_Ts_Avc_Aac_16x9_640x360p_30Hz_1.2Mbps",
                            "NameModifier": "_360p"
                        }
                    ]
                }]
            }
        }

        try:
            response = mediaconvert.create_job(**job_settings)
            job_id = response["Job"]["Id"]
            print(f"Created MediaConvert job {job_id} for {object_key}")

            # Save entry in DynamoDB
            table.put_item(Item={
                "VideoID": video_id,
                "title": object_key.split("/")[-1],
                "status": "PROCESSING",
                "jobId": job_id,
                "createdAt": datetime.utcnow().isoformat()
            })

        except Exception as e:
            print(f"Error creating MediaConvert job for {object_key}: {str(e)}")
            raise

    return {"statusCode": 200, "body": "MediaConvert job submitted"}
