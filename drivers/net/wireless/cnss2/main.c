	plat_priv->ctrl_params.quirks = CNSS_QUIRKS_DEFAULT;
	/* Haydn's ADSP pcie_drv rpmsg channel does not establish the DRV
	 * connection with this WLAN firmware. Requiring drv_connected in
	 * cnss_pci_suspend() makes cnss_pci_suspend return -EAGAIN on every
	 * screen-off, so the device never enters deep suspend. Disable the
	 * DRV suspend gate for this board kernel.
	 */
	plat_priv->ctrl_params.quirks |= BIT(DISABLE_DRV);
