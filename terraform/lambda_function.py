import json
import os
import boto3
from datetime import datetime

def lambda_handler(event, context):
    # Get the S3 bucket name from the environment variable
    bucket_name = os.environ.get('S3_BUCKET_NAME')
    if not bucket_name:
        return {
            'statusCode': 500,
            'body': json.dumps('Error: S3_BUCKET_NAME environment variable not set.')
        }

    # Create a file in the /tmp directory
    now = datetime.now()
    file_name = f"test-{now.strftime('%Y-%m-%d-%H-%M-%S')}.txt"
    file_path = f"/tmp/{file_name}"
    
    try:
        with open(file_path, "w") as f:
            f.write("Hello from Lambda!\n")
            f.write(f"This file was created at {now.isoformat()}.\n")
        
        # Upload the file to S3
        s3_client = boto3.client('s3')
        s3_client.upload_file(file_path, bucket_name, file_name)
        
        return {
            'statusCode': 200,
            'body': json.dumps(f"Successfully created and uploaded {file_name} to {bucket_name}.")
        }
    except Exception as e:
        print(e)
        return {
            'statusCode': 500,
            'body': json.dumps(f"Error processing file: {str(e)}")
        }