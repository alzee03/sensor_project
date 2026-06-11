COMPONENT=NodeAppC

# IPv6 prefix: with StaticIPAddressTosIdC, node N gets fec0::N (hex)
PFLAGS += -DIN6_PREFIX=\"fec0::\"

# Fix the radio channel so get-channel returns a known value
PFLAGS += -DCC2420_DEF_CHANNEL=26

# CC2420 TX power register value (31 = 0 dBm); get-tx-power reports this
PFLAGS += -DCC2420_DEF_RFPOWER=31

# RPL multihop routing. If bring-up gives trouble, comment these out,
# verify single-hop ping6 first, then re-enable.
PFLAGS += -DRPL_ROUTING
PFLAGS += -DRPL_STORING_MODE

# Uncomment for printf debugging over serial (115200, unframed)
#PFLAGS += -DPRINTFUART_ENABLED

TINYOS_ROOT_DIR?=../../..
include $(TINYOS_ROOT_DIR)/Makefile.include
