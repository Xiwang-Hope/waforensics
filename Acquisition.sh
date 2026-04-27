#!/bin/bash

# WhatsApp Forensics Acquisition Script
# For use with rooted Android emulator

# Color codes for better output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Function to check emulator connection
check_emulator() {
    echo -e "${BLUE}[*] Checking for emulator connection...${NC}"
    
    # Wait for device
    adb wait-for-device 2>/dev/null
    
    # Check if device is connected
    DEVICE_COUNT=$(adb devices 2>/dev/null | grep -c "emulator.*device$")
    
    if [ $DEVICE_COUNT -eq 0 ]; then
        echo -e "${RED}[-] No emulator found!${NC}"
        echo -e "${YELLOW}Please:${NC}"
        echo "  1. Start your Android emulator"
        echo "  2. Wait for it to fully boot"
        echo "  3. Run this script again"
        exit 1
    fi
    
    echo -e "${GREEN}[+] Emulator connected: $(adb devices 2>/dev/null | grep "emulator.*device$" | head -1)${NC}"
    
    # Wait for boot to complete
    echo -e "${BLUE}[*] Waiting for emulator to fully boot...${NC}"
    while [ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" != "1" ]; do
        sleep 2
    done
    echo -e "${GREEN}[+] Emulator fully booted${NC}"
}

# Function to acquire data from emulator
acquire_data() {
    echo -e "${GREEN}[*] Acquiring WhatsApp data...${NC}"
    
    # Run the ADB commands
    adb shell << EOF 2>/dev/null
su
cd /data
cd data
cp -r /data/data/com.whatsapp /sdcard/
exit
exit
EOF
    
    # Check if the copy was successful by verifying the directory exists
    if adb shell "ls /sdcard/com.whatsapp" 2>/dev/null | grep -q "No such file"; then
        return 1
    else
        return 0
    fi
}

# Function to pull data to case folder
pull_data() {
    echo -e "${GREEN}[*] Pulling data to ${CASE_FOLDER}...${NC}"
    
    # Pull WhatsApp data
    adb pull /sdcard/com.whatsapp "$CASE_FOLDER/" 2>/dev/null
    
    # Pull WhatsApp media
    adb pull /sdcard/Android/media/com.whatsapp "$CASE_FOLDER/media/" 2>/dev/null
    
    # Verify pull was successful
    if [ -d "$CASE_FOLDER/com.whatsapp" ] && [ "$(ls -A $CASE_FOLDER/com.whatsapp 2>/dev/null)" ]; then
        return 0
    else
        return 1
    fi
}

# Create case folder with timestamp
CASE_FOLDER="case_$(date +%Y%m%d_%H%M%S)"
mkdir -p "$CASE_FOLDER"
mkdir -p "$CASE_FOLDER/media"

echo -e "${BLUE}╔════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║ WHATSAPP FORENSICS ACQUISITION MODULE  ║${NC}"
echo -e "${BLUE}╚════════════════════════════════════════╝${NC}"

# Check emulator connection first
check_emulator

# PART 1: ACQUIRE DATA FROM EMULATOR WITH RETRY
while true; do
    echo -e "\n${YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    read -p "$(echo -e ${BLUE}"Press ENTER to acquire data from emulator..."${NC})"
    
    # Try to acquire data
    if acquire_data; then
        echo -e "${GREEN}[✓] DATA ACQUIRED SUCCESSFULLY${NC}"
        break
    else
        echo -e "${RED}[✗] DATA ACQUISITION FAILED${NC}"
        echo -e "${YELLOW}Failed to copy WhatsApp data from emulator.${NC}"
        echo -e "${YELLOW}Possible reasons:${NC}"
        echo "  - Emulator might not be rooted"
        echo "  - WhatsApp might not be installed"
        echo "  - Permission issues"
        
        while true; do
            read -p "$(echo -e ${BLUE}"Press ENTER to try again or 'q' to quit: "${NC})" choice
            if [ "$choice" = "q" ] || [ "$choice" = "Q" ]; then
                echo -e "${RED}[!] Acquisition aborted by user${NC}"
                exit 1
            else
                break
            fi
        done
    fi
done

# PART 2: PULL DATA TO CASE FOLDER
while true; do
    echo -e "\n${YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    read -p "$(echo -e ${BLUE}"Press ENTER to pull data to case folder..."${NC})"
    
    # Try to pull data
    if pull_data; then
        echo -e "${GREEN}[✓] DATA PULLED SUCCESSFULLY${NC}"
        break
    else
        echo -e "${RED}[✗] DATA PULL FAILED${NC}"
        echo -e "${YELLOW}Failed to pull data from emulator to case folder.${NC}"
        
        while true; do
            read -p "$(echo -e ${BLUE}"Press ENTER to retry pulling or 'q' to quit: "${NC})" choice
            if [ "$choice" = "q" ] || [ "$choice" = "Q" ]; then
                echo -e "${RED}[!] Acquisition aborted by user${NC}"
                exit 1
            else
                break
            fi
        done
    fi
done

# GENERATE SHA256 HASH VALUES
echo -e "\n${YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${GREEN}[*] Generating SHA256 hash values...${NC}"

# Generate combined hash for com.whatsapp folder (WhatsApp app data)
if [ -d "$CASE_FOLDER/com.whatsapp" ]; then
    HASH_APP_DATA=$(tar -c "$CASE_FOLDER/com.whatsapp" 2>/dev/null | sha256sum | cut -d' ' -f1)
else
    HASH_APP_DATA="FOLDER_NOT_FOUND"
fi

# Generate combined hash for media folder (WhatsApp media)
if [ -d "$CASE_FOLDER/media/com.whatsapp" ]; then
    HASH_MEDIA=$(tar -c "$CASE_FOLDER/media/com.whatsapp" 2>/dev/null | sha256sum | cut -d' ' -f1)
else
    HASH_MEDIA="FOLDER_NOT_FOUND"
fi

# Save hashes to file
echo "========================================" > "$CASE_FOLDER/hashes.txt"
echo "WhatsApp Forensics Hash Values" >> "$CASE_FOLDER/hashes.txt"
echo "Generated: $(date)" >> "$CASE_FOLDER/hashes.txt"
echo "========================================" >> "$CASE_FOLDER/hashes.txt"
echo "" >> "$CASE_FOLDER/hashes.txt"
echo "Hash value for com.whatsapp (WhatsApp app data): $HASH_APP_DATA" >> "$CASE_FOLDER/hashes.txt"
echo "Hash value for com.whatsapp (WhatsApp media folder): $HASH_MEDIA" >> "$CASE_FOLDER/hashes.txt"

# Display the hashes on screen
echo -e "\n${GREEN}════════════════════════════════════════${NC}"
echo -e "${GREEN}HASH VALUES GENERATED${NC}"
echo -e "${GREEN}════════════════════════════════════════${NC}"
echo -e "\n${BLUE}Hash value for com.whatsapp (WhatsApp app data):${NC} ${YELLOW}${HASH_APP_DATA}${NC}"
echo -e "${BLUE}Hash value for com.whatsapp (WhatsApp media folder):${NC} ${YELLOW}${HASH_MEDIA}${NC}"

# FORENSIC WRITE PROTECTION - DOUBLE LAYER
echo -e "\n${YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${BLUE}[*] APPLYING FORENSIC WRITE PROTECTION ${NC}"
echo -e "${YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"

# Make app data folder read-only (Method 1: Simple)
if [ -d "$CASE_FOLDER/com.whatsapp" ]; then
    chmod -R -w "$CASE_FOLDER/com.whatsapp"
    echo -e "${GREEN}[✓] Layer 1: WhatsApp App Data folder is now READ-ONLY${NC}"
fi

# Make media folder read-only (Method 1: Simple)
if [ -d "$CASE_FOLDER/media/com.whatsapp" ]; then
    chmod -R -w "$CASE_FOLDER/media/com.whatsapp"
    echo -e "${GREEN}[✓] Layer 1: WhatsApp Media folder is now READ-ONLY${NC}"
fi

# Remove write for owner, group, and others (Method 2: Explicit)
if [ -d "$CASE_FOLDER/com.whatsapp" ]; then
    chmod -R u-w,g-w,o-w "$CASE_FOLDER/com.whatsapp"
    echo -e "${GREEN}[✓] Layer 2: Write permissions REMOVED for owner, group, and others on App Data${NC}"
fi

if [ -d "$CASE_FOLDER/media/com.whatsapp" ]; then
    chmod -R u-w,g-w,o-w "$CASE_FOLDER/media/com.whatsapp"
    echo -e "${GREEN}[✓] Layer 2: Write permissions REMOVED for owner, group, and others on Media${NC}"
fi

# Also protect the hash file
if [ -f "$CASE_FOLDER/hashes.txt" ]; then
    chmod -w "$CASE_FOLDER/hashes.txt"
    chmod u-w,g-w,o-w "$CASE_FOLDER/hashes.txt"
    echo -e "${GREEN}[✓] Hash file is now READ-ONLY (both methods applied)${NC}"
fi

# Protect parent folders
chmod -w "$CASE_FOLDER/com.whatsapp" 2>/dev/null
chmod u-w,g-w,o-w "$CASE_FOLDER/com.whatsapp" 2>/dev/null
chmod -w "$CASE_FOLDER/media" 2>/dev/null
chmod u-w,g-w,o-w "$CASE_FOLDER/media" 2>/dev/null

echo -e "\n${GREEN}[✓] DOUBLE LAYER FORENSIC WRITE PROTECTION APPLIED${NC}"
#echo -e "${YELLOW}  → Method 1: chmod -R -w (simple recursive remove write)${NC}"
#echo -e "${YELLOW}  → Method 2: chmod -R u-w,g-w,o-w (explicit permission removal)${NC}"
echo -e "${YELLOW}  → Evidence is now FULLY PROTECTED in READ-ONLY mode${NC}"


# Summary report
echo -e "\n${GREEN}════════════════════════════════════════${NC}"
echo -e "${GREEN}ACQUISITION COMPLETE${NC}"
echo -e "${GREEN}════════════════════════════════════════${NC}"
echo -e "${YELLOW}Evidence saved to: ${CASE_FOLDER}${NC}"
echo -e "${YELLOW}Hash file: ${CASE_FOLDER}/hashes.txt${NC}"

# Show sizes for both folders
echo -e "\n${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${BLUE}FOLDER SIZES:${NC}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"

# Show size for WhatsApp app data folder
if [ -d "$CASE_FOLDER/com.whatsapp" ]; then
    APP_SIZE=$(du -sh "$CASE_FOLDER/com.whatsapp" 2>/dev/null | cut -f1)
    echo -e "${GREEN}✓ WhatsApp App Data size:${NC} ${YELLOW}${APP_SIZE}${NC}"
    
    # Also show number of files
    APP_FILES=$(find "$CASE_FOLDER/com.whatsapp" -type f 2>/dev/null | wc -l)
    echo -e "  ${BLUE}↳ Files:${NC} ${APP_FILES}"
else
    echo -e "${RED}✗ WhatsApp App Data folder not found${NC}"
fi

echo ""

# Show size for WhatsApp media folder
if [ -d "$CASE_FOLDER/media/com.whatsapp" ]; then
    MEDIA_SIZE=$(du -sh "$CASE_FOLDER/media/com.whatsapp" 2>/dev/null | cut -f1)
    echo -e "${GREEN}✓ WhatsApp Media size:${NC} ${YELLOW}${MEDIA_SIZE}${NC}"
    
    # Also show number of files
    MEDIA_FILES=$(find "$CASE_FOLDER/media/com.whatsapp" -type f 2>/dev/null | wc -l)
    echo -e "  ${BLUE}↳ Files:${NC} ${MEDIA_FILES}"
else
    echo -e "${RED}✗ WhatsApp Media folder not found${NC}"
fi

echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"

# Show total size
TOTAL_SIZE=$(du -sh "$CASE_FOLDER" 2>/dev/null | cut -f1)
TOTAL_FILES=$(find "$CASE_FOLDER" -type f 2>/dev/null | wc -l)
echo -e "${GREEN}✓ Total evidence size:${NC} ${YELLOW}${TOTAL_SIZE}${NC}"
echo -e "${GREEN}✓ Total files:${NC} ${YELLOW}${TOTAL_FILES}${NC}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"

echo -e "\n${BLUE}Chain of custody:${NC}"
echo -e "  - Acquisition timestamp: $(date)"
echo -e "  - Hash algorithm: SHA256"
echo -e "  - Write protection: ${GREEN}[✓] ENFORCED${NC}"
echo -e "  - Evidence preserved for forensic analysis"