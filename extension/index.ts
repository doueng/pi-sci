import { realpathSync } from "node:fs";
import { dirname, resolve } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

// Pi's entry point for this package. It resolves its real path first, so a
// symlink to this file or to the checkout (as stow makes) still finds src/.
export default async function sciCodemode(pi: ExtensionAPI) {
	const here = dirname(realpathSync(fileURLToPath(import.meta.url)));
	const implementation = pathToFileURL(resolve(here, "../src/extension.ts"));
	const factory = (await import(implementation.href)).default;
	return factory(pi);
}
