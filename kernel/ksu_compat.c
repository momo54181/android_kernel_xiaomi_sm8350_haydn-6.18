// SPDX-License-Identifier: GPL-2.0-only
/* Compatibility symbol for SukiSU Ultra LKM (kernelsu.ko) when KASAN is disabled. */
#include <linux/kasan-enabled.h>
#include <linux/jump_label.h>
#include <linux/export.h>

#ifndef CONFIG_KASAN
DEFINE_STATIC_KEY_FALSE(kasan_flag_enabled);
EXPORT_SYMBOL_GPL(kasan_flag_enabled);
#endif
