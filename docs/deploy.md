# hatchbox deploy

deploy the app and read its build output

* [`hatchbox deploy`](#hatchbox-deploy)
* [`hatchbox deploy:log`](#hatchbox-deploylog)

## hatchbox deploy

Deploy the app's branch, or one commit.

```
Usage: hatchbox deploy

Flags:
  -a, --app APP        app to run command against
  -r, --remote REMOTE  remote saved for this repo in ~/.hatchbox to run command against
      --sha SHA        deploy this commit instead of the tip of the branch
  -t, --tail           stream the build and wait for the deploy to finish
```

Returns once Hatchbox has queued the deploy. Pass --tail to stream the build, or read it later with hatchbox deploy:log.

Examples:

```
$ hatchbox deploy
Deploying main to fpd... queued, release 4212

$ hatchbox deploy --tail
Deploying main to fpd... queued, release 4213
-----> Starting deployment
...
Verifying deploy... done
```

## hatchbox deploy:log

View the output of the latest deploy.

```
Usage: hatchbox deploy:log

Flags:
  -a, --app APP        app to run command against
  -r, --remote REMOTE  remote saved for this repo in ~/.hatchbox to run command against
  -t, --tail           keep streaming until the deploy finishes, if it's still running
```

hatchbox releases:output reads the output of older deploys.

Examples:

```
$ hatchbox deploy
Deploying main to fpd... queued, release 4212
$ hatchbox deploy:log --tail
-----> Starting deployment
...
Verifying deploy... done
```
