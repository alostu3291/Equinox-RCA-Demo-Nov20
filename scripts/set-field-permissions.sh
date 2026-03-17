#!/bin/bash

# Script to set Field-Level Security for FreezeRequest__c fields
# Run this to make all fields visible to System Administrator profile

echo "Setting Field-Level Security for FreezeRequest__c fields..."
echo ""

# List of non-required fields that need visibility
fields=(
  "Account__c"
  "Decision_Type__c"
  "Decision_Reason__c"
  "Actual_Start_Date__c"
  "Actual_End_Date__c"
  "Reason_Category__c"
  "Reason_Notes__c"
  "Amendment_ID__c"
  "Freeze_Duration_Days__c"
)

echo "You need to manually set field-level security in Salesforce UI:"
echo ""
echo "1. Go to Setup → Object Manager → Freeze Request"
echo "2. Click on 'Fields & Relationships'"
echo "3. For EACH field below, click on it and then 'Set Field-Level Security':"
echo ""

for field in "${fields[@]}"; do
  echo "   ☐ $field"
done

echo ""
echo "4. Check 'Visible' for your profile (e.g., System Administrator)"
echo "5. Click 'Save'"
echo ""
echo "OR use this SF CLI command to assign the permission set once you manually fix it:"
echo ""
echo "sf org assign permset --name Freeze_Management_Access --target-org Equinox"
echo ""
echo "Note: Required fields (Status__c, Asset__c, Requested_Start_Date__c, Requested_End_Date__c)"
echo "      are automatically visible and don't need FLS settings."
