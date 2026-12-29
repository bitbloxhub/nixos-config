//// The degoog extension entrypoint exported to Albedo's registry.

import albedo_ext_degoog/extension as degoog
import albedo_sdk/extension

pub fn extension() -> extension.Extension {
  degoog.extension()
}
