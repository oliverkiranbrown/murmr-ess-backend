#!/bin/bash

# Load the environment variables from the .env file
source .env

# Create Admin User
kubectl exec -n ess -it deploy/ess-matrix-authentication-service -- mas-cli manage register-user -- --username $ADMIN_USERNAME --password $ADMIN_PASSWORD  --admin

# Create three initial test users
kubectl exec -n ess -it deploy/ess-matrix-authentication-service -- mas-cli manage register-user -- --username $TEST_USER_ONE --password $TEST_USER_ONE_PASSWORD
kubectl exec -n ess -it deploy/ess-matrix-authentication-service -- mas-cli manage register-user -- --username $TEST_USER_TWO  --password $TEST_USER_TWO_PASSWORD
kubectl exec -n ess -it deploy/ess-matrix-authentication-service -- mas-cli manage register-user -- --username $TEST_USER_THREE --password $TEST_USER_THREE_PASSWORD
