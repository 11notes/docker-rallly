package main

import (
	"os"
	"github.com/11notes/go-eleven"
)

func main() {
	// switch dir
	if err := os.Chdir("/opt/rallly"); err != nil {
		eleven.LogFatal("could not switch directory: %s", err.Error())
	}

	// run migrations
	if os.Getenv("SKIP_MIGRATIONS") != "true" {
		_, err := eleven.Util.Run("/usr/local/bin/node", []string{"node_modules/prisma/build/index.js", "migrate", "deploy"}, []string{})
		if err != nil {
			eleven.LogFatal("could not run migrations: %s", err.Error())
		}
	}

	// start app
	eleven.Container.Run("/usr/local/bin", "node", []string{"apps/web/server.js"}, []string{})
}