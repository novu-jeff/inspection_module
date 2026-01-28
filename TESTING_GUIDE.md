# Testing Guide for Autofill Feature

## Quick Start Testing Commands

### 1. Clean Build (Recommended for Database Schema Changes)
```bash
flutter clean
flutter pub get
flutter run
```

### 2. Alternative: Uninstall App First (For Fresh Database)
```bash
# On Android
adb uninstall com.novusurge.inspection  # or your package name

# On iOS (via Xcode or device)
# Then run:
flutter run
```

## Testing Steps

### Step 1: Verify Database Migration
1. Run the app
2. The database should automatically migrate from version 7 → 8
3. Check console logs for: `"Migration: Added meter fields to concessionaires table"`

### Step 2: Re-import Data (If Needed)
If you have an existing database, you can re-import to get the new fields:
1. Navigate to Config/Settings page (if available)
2. Use "Re-import Concessionaires" button
3. This will reload data with the new meter fields

### Step 3: Test Autofill with Different Account Types

#### Test Case 1: Account with Valid Address
- **Account Number**: `06-0602-0010`
- **Expected**:
  - ✅ Address should show: `"SAN BASILIO #2-B,SANTA RITA"` (NOT "Sta. Rita, Pampanga")
  - ✅ Meter fields should be empty/null (since they're NaN in JSON)
  - ✅ You should be able to select from dropdowns

#### Test Case 2: Account with Valid Meter Data
- **Account Number**: `06-0602-0020` (check JSON for accounts with meter_brand, meter_type, etc.)
- **Expected**:
  - ✅ Address should autofill correctly
  - ✅ Meter brand, type, form, wire, class should autofill if present
  - ✅ All fields should be editable

#### Test Case 3: Account with NaN Values
- **Account Number**: `06-0602-0010` (has NaN for meter fields)
- **Expected**:
  - ✅ Address should show actual address
  - ✅ Meter fields should be empty/selectable
  - ✅ Dropdowns should be populated from database
  - ✅ You can select values from dropdowns

### Step 4: Verify Dropdown Population
1. Select any account
2. Check that dropdowns are populated with values from database
3. Try selecting different values - they should all be editable

### Step 5: Test Edge Cases
- ✅ Search with partial account number
- ✅ Search with account number that has multiple matches
- ✅ Verify all fields remain editable after autofill
- ✅ Test saving with autofilled data
- ✅ Test saving with manually selected dropdown values

## What to Look For

### ✅ Success Indicators:
- Address shows actual address from JSON (not generic "Sta. Rita, Pampanga")
- Meter fields autofill when data exists in database
- Dropdowns are populated from database values
- Fields with NaN/null values allow manual selection
- All fields remain editable after autofill
- No dropdown errors (like "There should be exactly one item...")

### ❌ Issues to Watch For:
- Address always showing "Sta. Rita, Pampanga"
- Dropdown errors when selecting account
- Meter fields not autofilling when data exists
- Dropdowns empty or not loading
- Fields not editable after autofill

## Debug Commands

### Check Database Content
```bash
# If you have adb access, you can check the database:
adb shell
run-as com.novusurge.inspection  # your package name
cd databases
sqlite3 novusurge.db
.tables
SELECT account_no, address, meter_brand, meter_type FROM concessionaires LIMIT 5;
```

### View Console Logs
Watch for these debug messages in console:
- `"DEBUG - Meter data from DB:"` - Shows what data is being loaded
- `"Migration: Added meter fields..."` - Confirms migration ran
- `"Concessionaire import completed..."` - Confirms data import

## Quick Test Accounts from JSON

Based on the JSON structure, here are some test accounts:

1. **Account with NaN values**: `06-0602-0010`
   - Address: "SAN BASILIO #2-B,SANTA RITA"
   - All meter fields: NaN

2. **Account with some data**: Check JSON for accounts with:
   - `meter_brand`: "POWER" or other values
   - `wire`: 2, 3, 4 (numbers)
   - `class`: 15, 20, 30, etc. (numbers)

## Troubleshooting

### If migration doesn't run:
1. Uninstall app completely
2. Run `flutter clean`
3. Reinstall with `flutter run`

### If data doesn't autofill:
1. Check console for debug messages
2. Verify database has the new columns: `meter_type`, `meter_form`, `wire`, `meter_class`
3. Re-import concessionaires data using Config page

### If dropdowns are empty:
1. Check that `_loadDropdownData()` is being called
2. Verify database has values in the meter fields
3. Check console for errors during dropdown loading
