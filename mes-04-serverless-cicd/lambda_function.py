import json

def lambda_handler(event, context):
return {
'statusCode':200,
'body':json.dumps('Deploy automatico via GitHub Actions funcionando 100%!')
}
