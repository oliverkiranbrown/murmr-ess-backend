#!/bin/bash

# Load the environment variables from the .env file
source .env

# Create Admin User
kubectl exec -n ess -it deploy/ess-matrix-authentication-service -- \
  mas-cli manage register-user $ADMIN_USERNAME \
    --yes \
    --password $ADMIN_PASSWORD \
    --admin \
    --display-name "Admin User"

# Create three initial test users
kubectl exec -n ess -it deploy/ess-matrix-authentication-service -- \
  mas-cli manage register-user $TEST_USER_ONE \
    --yes \
    --password $TEST_USER_ONE_PASSWORD \
    --display-name "Alice Abbacus" \
    --no-admin

kubectl exec -n ess -it deploy/ess-matrix-authentication-service -- \
  mas-cli manage register-user $TEST_USER_TWO \
    --yes \
    --password $TEST_USER_TWO_PASSWORD \
    --display-name "Bob Booter" \
    --no-admin

kubectl exec -n ess -it deploy/ess-matrix-authentication-service -- \
  mas-cli manage register-user $TEST_USER_THREE \
    --yes \
    --password $TEST_USER_THREE_PASSWORD \
    --display-name "Charlie Cantankerous" \
    --no-admin

# Provision all users
kubectl exec -n ess -it deploy/ess-matrix-authentication-service -- \
  mas-cli manage provision-all-users
