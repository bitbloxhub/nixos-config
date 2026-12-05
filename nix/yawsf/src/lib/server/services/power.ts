import { readdir, readFile } from "node:fs/promises"

import type { NotificationService } from "./notifications"

const powerSupplyPath = "/sys/class/power_supply"
const pollInterval = 500

export interface PowerService {
	stop(): Promise<void>
}

export function startPower(notifications: NotificationService): PowerService {
	let initialized = false
	let checking = false
	let stopped = false
	let wasConnected = true
	let unpluggedNotification: number | null = null

	const check = async () => {
		if (stopped || checking) return
		checking = true
		try {
			const supplies = await readdir(powerSupplyPath)
			if (!supplies.some((supply) => supply.startsWith("BAT"))) return
			const connected = (
				await Promise.all(
					supplies
						.filter((supply) => !supply.startsWith("BAT"))
						.map(async (supply) => {
							try {
								return (
									(
										await readFile(
											`${powerSupplyPath}/${supply}/online`,
											"utf8",
										)
									).trim() === "1"
								)
							} catch {
								return false
							}
						}),
				)
			).some(Boolean)
			if (stopped) return
			if (!initialized) {
				initialized = true
				wasConnected = connected
				return
			}
			if (wasConnected && !connected) {
				unpluggedNotification = notifications.notify(
					"Device unplugged",
					"The device has been unplugged.",
					2,
					0,
				)
			} else if (!wasConnected && connected && unpluggedNotification !== null) {
				notifications.dismiss(unpluggedNotification)
				unpluggedNotification = null
			}
			wasConnected = connected
		} catch (error) {
			console.warn("failed to read power supply state", error)
		} finally {
			checking = false
		}
	}

	void check()
	const timer = setInterval(() => void check(), pollInterval)
	timer.unref()
	return {
		async stop() {
			stopped = true
			clearInterval(timer)
			if (unpluggedNotification !== null) notifications.dismiss(unpluggedNotification)
		},
	}
}
