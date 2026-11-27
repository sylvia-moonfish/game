# dev/ is loaded in debug builds only and uses no class_name

The dev flags, the debug bridge and the screenshot code in `dev/` are preloaded only in debug builds and never declare a `class_name`, and the release export excludes the folder. A release build therefore never references a class that isn't shipped.
