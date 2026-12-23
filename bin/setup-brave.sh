#!/bin/bash
set -euo pipefail

##
# Disables AI, crypto (Rewards, Wallet, Web3 DNS), VPN, News, ads and telemetry, and applies
# consistent settings across all profiles for Brave Browser on macOS.
#
# Policy and preference names were checked against Brave 1.101 (Chromium 159). Brave renames
# and drops these between releases: after an update, check brave://policy for "Unknown policy".

BRAVE_DIR="$HOME/Library/Application Support/BraveSoftware/Brave-Browser"
MANAGED_PREFS_DIR="/Library/Managed Preferences"
POLICY_FILE="$MANAGED_PREFS_DIR/com.brave.Browser.plist"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

log_info() { echo -e "${GREEN}[INFO]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }

# Check dependencies
if ! command -v jq &> /dev/null; then
    log_error "jq is required. Install with: brew install jq"
    exit 1
fi

# Check if Brave is running
if pgrep -x "Brave Browser" > /dev/null; then
    log_warn "Brave is currently running."
    read -p "Close Brave and continue? (y/n) " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        osascript -e 'quit app "Brave Browser"'
        sleep 2
    else
        log_error "Please close Brave manually and re-run this script."
        exit 1
    fi
fi

echo "======================================"
echo "  Brave Browser Setup"
echo "======================================"
echo

# List profiles
log_info "Detected profiles:"
LOCAL_STATE="$BRAVE_DIR/Local State"
if [[ -f "$LOCAL_STATE" ]]; then
    jq -r '.profile.info_cache | to_entries[] | "  - \(.key): \(.value.name)"' "$LOCAL_STATE"
else
    log_warn "Could not read Local State file"
fi
echo

# Install managed policies
log_info "Installing managed policies (requires sudo)..."

sudo mkdir -p "$MANAGED_PREFS_DIR"

sudo tee "$POLICY_FILE" > /dev/null << 'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <!-- === DISABLE BLOAT === -->

    <!-- Brave Rewards (BAT crypto) -->
    <key>BraveRewardsDisabled</key>
    <true/>

    <!-- Brave Wallet (crypto wallet) -->
    <key>BraveWalletDisabled</key>
    <true/>

    <!-- IPFS (Web3 content addressing) -->
    <key>IPFSEnabled</key>
    <false/>

    <!-- Brave VPN -->
    <key>BraveVPNDisabled</key>
    <true/>

    <!-- Leo AI Assistant -->
    <key>BraveAIChatEnabled</key>
    <false/>

    <!-- Brave News (the policy is BraveNewsDisabled; BraveNewsEnabled does not exist) -->
    <key>BraveNewsDisabled</key>
    <true/>

    <!-- Local/on-device AI (semantic history search, model downloads) -->
    <key>BraveLocalAIEnabled</key>
    <false/>

    <!-- Email Aliases (Brave-account feature) -->
    <key>EmailAliasesEnabled</key>
    <false/>

    <!-- Brave Playlist -->
    <key>BravePlaylistEnabled</key>
    <false/>

    <!-- Price tracking -->
    <key>ShoppingListEnabled</key>
    <false/>

    <!-- === PRIVACY === -->

    <!-- Block third-party cookies -->
    <key>BlockThirdPartyCookies</key>
    <true/>

    <!-- Send the Global Privacy Control (Sec-GPC) header -->
    <key>BraveGlobalPrivacyControlEnabled</key>
    <true/>

    <!-- Sites cannot query whether payment methods are saved -->
    <key>PaymentMethodQueryEnabled</key>
    <false/>

    <!-- Disable search suggestions (prevents keystroke leakage) -->
    <key>SearchSuggestEnabled</key>
    <false/>

    <!-- Disable URL predictions -->
    <key>NetworkPredictionOptions</key>
    <integer>2</integer>

    <!-- === TELEMETRY === -->

    <!-- Safe Browsing stays on (standard protection); turn off the extras that send data.
         SafeBrowsingExtendedReportingEnabled was removed upstream, so it is not set here. -->
    <key>SafeBrowsingSurveysEnabled</key>
    <false/>

    <key>SafeBrowsingDeepScanningEnabled</key>
    <false/>

    <!-- Feedback surveys and network error reports (Domain Reliability) -->
    <key>FeedbackSurveysEnabled</key>
    <false/>

    <key>DomainReliabilityAllowed</key>
    <false/>

    <!-- Disable metrics/usage reporting -->
    <key>MetricsReportingEnabled</key>
    <false/>

    <!-- Disable URL-keyed anonymized data collection -->
    <key>UrlKeyedAnonymizedDataCollectionEnabled</key>
    <false/>

    <!-- Disable cloud spell check (sends text to cloud) -->
    <key>SpellCheckServiceEnabled</key>
    <false/>

    <!-- Disable Brave P3A (privacy-preserving product analytics) -->
    <key>BraveP3AEnabled</key>
    <false/>

    <!-- Disable the daily usage ping -->
    <key>BraveStatsPingEnabled</key>
    <false/>

    <!-- Web Discovery (shares anonymised browsing data with Brave Search) -->
    <key>BraveWebDiscoveryEnabled</key>
    <false/>

    <!-- Wayback Machine lookups (sends 404 URLs to archive.org) -->
    <key>BraveWaybackMachineEnabled</key>
    <false/>

    <!-- Remote suggestions on navigation errors -->
    <key>AlternateErrorPagesEnabled</key>
    <false/>

    <!-- Remote password leak checks -->
    <key>PasswordLeakDetectionEnabled</key>
    <false/>

    <!-- === SECURITY === -->

    <!-- Disable Chrome Remote Desktop firewall traversal -->
    <key>RemoteAccessHostFirewallTraversal</key>
    <false/>


    <!-- === POWER USER === -->

    <!-- Never ask to become the default browser -->
    <key>DefaultBrowserSettingEnabled</key>
    <false/>

    <!-- Allow incognito -->
    <key>IncognitoModeAvailability</key>
    <integer>0</integer>

    <!-- Enable developer tools -->
    <key>DeveloperToolsAvailability</key>
    <integer>1</integer>
</dict>
</plist>
PLIST

sudo chmod 644 "$POLICY_FILE"
sudo chown root:wheel "$POLICY_FILE"

log_info "Managed policies installed at $POLICY_FILE"

# Patch per-profile preferences
patch_profile() {
    local profile_dir="$1"
    local prefs="$profile_dir/Preferences"
    local profile_name
    profile_name=$(basename "$profile_dir")

    if [[ ! -f "$prefs" ]]; then
        log_warn "Skipping $profile_name (no Preferences file)"
        return
    fi

    log_info "Patching profile: $profile_name"

    jq '
        # === TOOLBAR CLEANUP ===
        .brave.ai_chat.show_toolbar_button = false |
        .brave.wallet.show_wallet_icon_on_toolbar = false |
        .brave.rewards.show_brave_rewards_button_in_location_bar = false |
        .brave.brave_vpn.show_button = false |
        .brave.today.should_show_toolbar_button = false |

        # Sidebar: 0 = always, 1 = on mouse over, 3 = never (2 is a removed option)
        .brave.sidebar.sidebar_show_option = 3 |

        # === NEW TAB PAGE CLEANUP ===
        .brave.new_tab_page.show_brave_news = false |
        .brave.new_tab_page.show_background_image = false |
        .brave.new_tab_page.show_branded_background_image = false |
        .brave.new_tab_page.show_sponsored_sites = false |
        .brave.new_tab_page.show_stats = false |
        .brave.new_tab_page.show_clock = true |
        .brave.new_tab_page.show_rewards = false |
        .brave.new_tab_page.show_brave_vpn = false |
        .brave.new_tab_page.show_binance = false |
        .brave.new_tab_page.show_gemini = false |
        .ntp.shortcust_visible = true |

        # === DISABLE FEATURES ===
        .brave.ai_chat.enabled = false |
        .brave.today.opted_in = false |

        # === CRYPTO & ADS ===
        .brave.rewards.enabled = false |
        .brave.rewards.inline_tip_buttons_enabled = false |
        .brave.brave_ads.enabled = false |
        .brave.brave_ads.opted_in_to_search_result_ads = false |
        .brave.brave_ads.should_allow_ads_subdivision_targeting = false |
        # Wallet provider for web3 sites: 1 = none (0 is the deprecated "ask")
        .brave.wallet.default_wallet2 = 1 |
        .brave.wallet.default_solana_wallet = 1 |
        .brave.wallet.default_cardano_wallet = 1 |
        .brave.wallet.nft_discovery_enabled = false |

        # === POWER USER SETTINGS ===
        .omnibox.prevent_url_elisions = true |
        .enable_quic = true |
        .browser.show_home_button = false |

        # === DEVELOPER SETTINGS ===
        .devtools.preferences.currentDockState = "\"undocked\"" |
        .devtools.preferences.jsSourceMapsEnabled = "true" |
        .devtools.preferences.cssSourceMapsEnabled = "true" |

        # === PRIVACY EXTRAS ===
        .enable_do_not_track = true |
        .autofill.credit_card_enabled = false |
        .autofill.profile_enabled = false |
        .webrtc.ip_handling_policy = "default_public_interface_only" |

        # === PERFORMANCE ===
        .performance_tuning.high_efficiency_mode.state = 2 |
        .net.network_prediction_options = 2
    ' "$prefs" > "$prefs.tmp" && mv "$prefs.tmp" "$prefs"
}

# Browser-wide preferences live in Local State, not in each profile
if [[ -f "$LOCAL_STATE" ]]; then
    log_info "Patching Local State..."
    jq '
        # Web3 domain resolution (.eth, .sol, .crypto): 1 = disabled
        .brave.ens.resolve_method = 1 |
        .brave.ens.offchain_resolve_method = 1 |
        .brave.sns.resolve_method = 1 |
        .brave.unstoppable_domains.resolve_method = 1 |
        .brave.ipfs.resolve_method = 1
    ' "$LOCAL_STATE" > "$LOCAL_STATE.tmp" && mv "$LOCAL_STATE.tmp" "$LOCAL_STATE"
fi

log_info "Patching per-profile preferences..."

for profile in "$BRAVE_DIR/Default" "$BRAVE_DIR"/Profile\ *; do
    if [[ -d "$profile" ]]; then
        patch_profile "$profile"
    fi
done

echo
log_info "Setup complete! Restart Brave for all changes to take effect."
log_info "Run 'brave://policy' in Brave to verify managed policies."
