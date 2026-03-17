#!/bin/bash

# Deploy Freeze Management System
# Run from project root: ./scripts/deploy-freeze-management.sh

echo "🚀 Deploying Freeze Management System..."

# Deploy using package manifest
echo "📦 Deploying custom objects, fields, and Apex classes..."
sf project deploy start -x manifest/freeze-management-package.xml

echo ""
echo "✅ Deployment complete!"
echo ""
echo "⚠️  MANUAL STEPS REQUIRED:"
echo "1. Setup → Asset → Status picklist → Add values: Freeze_Pending, Frozen"
echo "2. Run: sf apex run -f scripts/schedule-freeze-job.apex"
echo "3. Update Product2 records: Set Allows_Freezes__c = true"
echo ""
echo "📖 Full guide: docs/FREEZE-DEPLOYMENT-GUIDE.md"
