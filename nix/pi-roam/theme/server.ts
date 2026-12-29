import { readFile } from "node:fs/promises";
import { pluginFile } from "@earendil-works/chord/plugins";
import { contribute, defineFacet } from "@earendil-works/pi-roam/v1";
import { Http } from "@earendil-works/pi-roam/v1/server";
import { themePlugin } from "./plugin.ts";

export default defineFacet((host) => {
	contribute(host, themePlugin.id("fonts"), (self) => {
		self.contribute(Http, {
			routes: {
				[`GET ${themePlugin.route("fonts/*")}`]: {
					public: true,
					handler: async (request) => {
						const name = request.params["*"] ?? "";
						// Only Fontsource's Fira Code stylesheets and font files are exposed.
						if (
							!/^(400\.css|700\.css|files\/fira-code-[a-z0-9-]+\.(woff2|woff))$/.test(
								name,
							)
						) {
							return { kind: "error", status: 404 };
						}
						try {
							const body = await readFile(
								pluginFile(
									`node_modules/@fontsource/fira-code/${name}`,
								),
							);
							const mime = name.endsWith(".css")
								? "text/css"
								: name.endsWith(".woff2")
									? "font/woff2"
									: "font/woff";
							return {
								kind: "bytes",
								mime,
								size: body.length,
								read: async (offset, length) =>
									body.subarray(offset, offset + length),
							};
						} catch {
							return { kind: "error", status: 404 };
						}
					},
				},
			},
		});
	});
});
