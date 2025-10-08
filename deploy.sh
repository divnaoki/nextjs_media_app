#!/bin/bash
# deploy.sh

set -e

ENVIRONMENT=${1:-staging}
REGION=${2:-ap-northeast-1}
DB_PASSWORD=${3}

if [ -z "$DB_PASSWORD" ]; then
    echo "Usage: ./deploy.sh <environment> <region> <db_password>"
    echo "Example: ./deploy.sh production ap-northeast-1 mySecurePassword123"
    exit 1
fi

echo "🚀 Deploying Media Management Service to $ENVIRONMENT environment..."
echo "Region: $REGION"

# Set VPC CIDR based on environment
if [ "$ENVIRONMENT" = "production" ]; then
    VPC_CIDR="10.0.0.0/16"
elif [ "$ENVIRONMENT" = "staging" ]; then
    VPC_CIDR="10.1.0.0/16"
else
    VPC_CIDR="10.2.0.0/16"
fi

echo "📋 Step 1: Deploying Infrastructure..."
aws cloudformation deploy \
  --template-file cloudformation/infrastructure.yml \
  --stack-name media-infrastructure-$ENVIRONMENT \
  --parameter-overrides \
    Environment=$ENVIRONMENT \
    VpcCidr=$VPC_CIDR \
  --region $REGION \
  --no-fail-on-empty-changeset

echo "✅ Infrastructure deployed successfully"

# Get VPC ID from infrastructure stack
VPC_ID=$(aws cloudformation describe-stacks \
  --stack-name media-infrastructure-$ENVIRONMENT \
  --query 'Stacks[0].Outputs[?OutputKey==`VPC`].OutputValue' \
  --output text \
  --region $REGION)

echo "📋 Step 2: Deploying Security..."
aws cloudformation deploy \
  --template-file cloudformation/security.yml \
  --stack-name media-security-$ENVIRONMENT \
  --parameter-overrides \
    Environment=$ENVIRONMENT \
    VPC=$VPC_ID \
  --capabilities CAPABILITY_NAMED_IAM \
  --region $REGION \
  --no-fail-on-empty-changeset

echo "✅ Security deployed successfully"

# Get security group and role information
PRIVATE_SUBNETS=$(aws cloudformation describe-stacks \
  --stack-name media-infrastructure-$ENVIRONMENT \
  --query 'Stacks[0].Outputs[?OutputKey==`PrivateSubnets`].OutputValue' \
  --output text \
  --region $REGION)

RDS_SG=$(aws cloudformation describe-stacks \
  --stack-name media-security-$ENVIRONMENT \
  --query 'Stacks[0].Outputs[?OutputKey==`RDSSecurityGroup`].OutputValue' \
  --output text \
  --region $REGION)

ELASTICACHE_SG=$(aws cloudformation describe-stacks \
  --stack-name media-security-$ENVIRONMENT \
  --query 'Stacks[0].Outputs[?OutputKey==`ElastiCacheSecurityGroup`].OutputValue' \
  --output text \
  --region $REGION)

echo "📋 Step 3: Deploying Database..."
aws cloudformation deploy \
  --template-file cloudformation/database.yml \
  --stack-name media-database-$ENVIRONMENT \
  --parameter-overrides \
    Environment=$ENVIRONMENT \
    VPC=$VPC_ID \
    PrivateSubnets=$PRIVATE_SUBNETS \
    RDSSecurityGroup=$RDS_SG \
    ElastiCacheSecurityGroup=$ELASTICACHE_SG \
    DBPassword=$DB_PASSWORD \
  --region $REGION \
  --no-fail-on-empty-changeset

echo "✅ Database deployed successfully"

# Get Lambda execution role
LAMBDA_ROLE=$(aws cloudformation describe-stacks \
  --stack-name media-security-$ENVIRONMENT \
  --query 'Stacks[0].Outputs[?OutputKey==`LambdaExecutionRole`].OutputValue' \
  --output text \
  --region $REGION)

echo "📋 Step 4: Deploying Storage..."
aws cloudformation deploy \
  --template-file cloudformation/storage.yml \
  --stack-name media-storage-$ENVIRONMENT \
  --parameter-overrides \
    Environment=$ENVIRONMENT \
    VPC=$VPC_ID \
    PrivateSubnets=$PRIVATE_SUBNETS \
    LambdaExecutionRole=$LAMBDA_ROLE \
  --region $REGION \
  --no-fail-on-empty-changeset

echo "✅ Storage deployed successfully"

# Get compute parameters
PUBLIC_SUBNETS=$(aws cloudformation describe-stacks \
  --stack-name media-infrastructure-$ENVIRONMENT \
  --query 'Stacks[0].Outputs[?OutputKey==`PublicSubnets`].OutputValue' \
  --output text \
  --region $REGION)

ALB_SG=$(aws cloudformation describe-stacks \
  --stack-name media-security-$ENVIRONMENT \
  --query 'Stacks[0].Outputs[?OutputKey==`ALBSecurityGroup`].OutputValue' \
  --output text \
  --region $REGION)

ECS_SG=$(aws cloudformation describe-stacks \
  --stack-name media-security-$ENVIRONMENT \
  --query 'Stacks[0].Outputs[?OutputKey==`ECSSecurityGroup`].OutputValue' \
  --output text \
  --region $REGION)

ECS_EXEC_ROLE=$(aws cloudformation describe-stacks \
  --stack-name media-security-$ENVIRONMENT \
  --query 'Stacks[0].Outputs[?OutputKey==`ECSTaskExecutionRole`].OutputValue' \
  --output text \
  --region $REGION)

ECS_TASK_ROLE=$(aws cloudformation describe-stacks \
  --stack-name media-security-$ENVIRONMENT \
  --query 'Stacks[0].Outputs[?OutputKey==`ECSTaskRole`].OutputValue' \
  --output text \
  --region $REGION)

DB_ENDPOINT=$(aws cloudformation describe-stacks \
  --stack-name media-database-$ENVIRONMENT \
  --query 'Stacks[0].Outputs[?OutputKey==`DatabaseEndpoint`].OutputValue' \
  --output text \
  --region $REGION)

CACHE_ENDPOINT=$(aws cloudformation describe-stacks \
  --stack-name media-database-$ENVIRONMENT \
  --query 'Stacks[0].Outputs[?OutputKey==`CacheEndpoint`].OutputValue' \
  --output text \
  --region $REGION)

MEDIA_BUCKET=$(aws cloudformation describe-stacks \
  --stack-name media-storage-$ENVIRONMENT \
  --query 'Stacks[0].Outputs[?OutputKey==`MediaFilesBucket`].OutputValue' \
  --output text \
  --region $REGION)

echo "📋 Step 5: Deploying Compute..."
aws cloudformation deploy \
  --template-file cloudformation/compute.yml \
  --stack-name media-compute-$ENVIRONMENT \
  --parameter-overrides \
    Environment=$ENVIRONMENT \
    VPC=$VPC_ID \
    PublicSubnets=$PUBLIC_SUBNETS \
    PrivateSubnets=$PRIVATE_SUBNETS \
    ALBSecurityGroup=$ALB_SG \
    ECSSecurityGroup=$ECS_SG \
    ECSTaskExecutionRole=$ECS_EXEC_ROLE \
    ECSTaskRole=$ECS_TASK_ROLE \
    DatabaseEndpoint=$DB_ENDPOINT \
    CacheEndpoint=$CACHE_ENDPOINT \
    MediaFilesBucket=$MEDIA_BUCKET \
    DatabasePassword=$DB_PASSWORD \
  --region $REGION \
  --no-fail-on-empty-changeset

echo "✅ Compute deployed successfully"

echo "📋 Step 6: Deploying Authentication..."
aws cloudformation deploy \
  --template-file cloudformation/auth.yml \
  --stack-name media-auth-$ENVIRONMENT \
  --parameter-overrides \
    Environment=$ENVIRONMENT \
  --region $REGION \
  --no-fail-on-empty-changeset

echo "✅ Authentication deployed successfully"

echo "📋 Step 7: Deploying Monitoring..."
aws cloudformation deploy \
  --template-file cloudformation/monitoring.yml \
  --stack-name media-monitoring-$ENVIRONMENT \
  --parameter-overrides \
    Environment=$ENVIRONMENT \
  --region $REGION \
  --no-fail-on-empty-changeset

echo "✅ Monitoring deployed successfully"

# Get deployment information
ALB_DNS=$(aws cloudformation describe-stacks \
  --stack-name media-compute-$ENVIRONMENT \
  --query 'Stacks[0].Outputs[?OutputKey==`LoadBalancerDNS`].OutputValue' \
  --output text \
  --region $REGION)

ECR_URI=$(aws cloudformation describe-stacks \
  --stack-name media-compute-$ENVIRONMENT \
  --query 'Stacks[0].Outputs[?OutputKey==`ECRRepository`].OutputValue' \
  --output text \
  --region $REGION)

echo ""
echo "🎉 Deployment completed successfully!"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📊 Deployment Summary:"
echo "  Environment: $ENVIRONMENT"
echo "  Region: $REGION"
echo "  Load Balancer URL: http://$ALB_DNS"
echo "  ECR Repository: $ECR_URI"
echo ""
echo "🔗 Next Steps:"
echo "  1. Build and push Docker image to ECR"
echo "  2. Update ECS service to deploy the application"
echo "  3. Configure domain name and SSL certificate"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Save deployment info to file
cat > deployment-info-$ENVIRONMENT.txt << EOF
Environment: $ENVIRONMENT
Region: $REGION
VPC ID: $VPC_ID
Load Balancer DNS: $ALB_DNS
ECR Repository: $ECR_URI
Database Endpoint: $DB_ENDPOINT
Cache Endpoint: $CACHE_ENDPOINT
Media Files Bucket: $MEDIA_BUCKET
EOF

echo "📝 Deployment information saved to: deployment-info-$ENVIRONMENT.txt"
