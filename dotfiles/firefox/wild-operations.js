// user.js of the wild-operations Firefox profile (the VPS, its domain and their
// accounts), applied at every start. Everything goes through Mullvad's SOCKS
// proxy, which exists only inside a Mullvad tunnel: without one, nothing loads,
// rather than going out by the home connection.
user_pref("network.proxy.type", 1);
user_pref("network.proxy.socks", "10.64.0.1");
user_pref("network.proxy.socks_port", 1080);
user_pref("network.proxy.socks_version", 5);
user_pref("network.proxy.socks_remote_dns", true);
user_pref("network.proxy.no_proxies_on", "");
user_pref("network.proxy.failover_direct", false);
// Extensions may not route around the proxy.
user_pref("network.proxy.allow_bypass", false);
// WebRTC reaches the network around the proxy.
user_pref("media.peerconnection.enabled", false);
// No DNS over HTTPS: lookups go through the proxy like the rest.
user_pref("network.trr.mode", 5);
