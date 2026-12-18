// SPDX-License-Identifier: GPL-2.0-only
/*
 * Shared routing lock for the QDSP6 audio modules.
 *
 * msm-pcm-routing (platform_dlkm) owns the routing tables, while the q6
 * module needs the same lock when it replays calibration data. Keeping the
 * lock in a module both sides already depend on (snd_event_dlkm) avoids a
 * circular module dependency between platform_dlkm and q6_dlkm.
 */
#include <linux/export.h>
#include <linux/module.h>
#include <linux/mutex.h>

DEFINE_MUTEX(routing_lock);
EXPORT_SYMBOL(routing_lock);

void msm_pcm_routing_acquire_lock(void);
void msm_pcm_routing_release_lock(void);

void msm_pcm_routing_acquire_lock(void)
{
	mutex_lock(&routing_lock);
}
EXPORT_SYMBOL(msm_pcm_routing_acquire_lock);

void msm_pcm_routing_release_lock(void)
{
	mutex_unlock(&routing_lock);
}
EXPORT_SYMBOL(msm_pcm_routing_release_lock);

MODULE_DESCRIPTION("QDSP6 audio routing lock");
MODULE_LICENSE("GPL v2");
