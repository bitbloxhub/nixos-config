import { defineFacet } from "@earendil-works/pi-roam/v1";
import { pageHold } from "@earendil-works/pi-roam/v1/web";
import "@catppuccin/palette/css/catppuccin.css";
import "./theme.css";
import { themePlugin } from "./plugin.ts";

function Fonts() {
	return (
		<>
			<link rel="stylesheet" href={themePlugin.route("fonts/400.css")} />
			<link rel="stylesheet" href={themePlugin.route("fonts/700.css")} />
		</>
	);
}

export default defineFacet((_host, self) => pageHold(self, Fonts));
