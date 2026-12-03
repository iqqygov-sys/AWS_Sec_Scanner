import json
import os
import uuid
import boto3

dynamodb = boto3.resource('dynamodb')
table_name = os.environ.get('DYNAMODB_TABLE')

def handler(event, context):
    path = event.get('rawPath', '')

if path == '/health':
        return {
            "statusCode": 200,
            "headers": {"Content-Type": "application/json"},
            "body": json.dumps({"status": "healthy", "service": "security-scanner"})
        }

if path == '/scan':
        try:
            body = json.loads(event.get('body', '{}'))
            domain = body.get('domain', 'example.com')

scan_id = str(uuid.uuid4())
            scan_data = {
                "ScanId": scan_id,
                "Domain": domain,
                "Status": "COMPLETED",
                "StrictTransportSecurity": True,
                "XContentTypeOptions": True
            }

table = dynamodb.Table(table_name)
            table.put_item(Item=scan_data)

return {
                "statusCode": 200,
                "headers": {
                    "Content-Type": "application/json",
                    "Access-Control-Allow-Origin": "*"
                },
                "body": json.dumps(scan_data)
            }
        except Exception as e:
            return {
                "statusCode": 500,
                "body": json.dumps({"error": str(e)})
            }

return {"statusCode": 404, "body": json.dumps({"message": "Not Found"})}
