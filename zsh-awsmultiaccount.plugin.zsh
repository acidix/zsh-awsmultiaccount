# AWS Multi-Account Management Plugin for Zap
# Migrated from oh-my-zsh plugin
# Prompt integration handled by Starship

function awsprofile () {
    if [ -z ${1} ] ; then
        unset AWS_PROFILE
    else
        export AWS_PROFILE=${1}
    fi
}

# Set PLUGIN_DIR to the directory containing this script
PLUGIN_DIR="$(dirname "$(realpath "${(%):-%x}")")"

function awsrole () {
    if [ -z ${1} ] ; then
        unset AWS_ACCESS_KEY_ID AWS_SESSION_TOKEN AWS_SECRET_ACCESS_KEY AWS_ROLE
    else
        # Determine which profile to use (current profile or default)
        local PROFILE_NAME="${AWS_PROFILE:-default}"
        
        if [[ $1 =~ ^[0-9]+$ ]]; then
            export AWS_ROLE=$(aws organizations describe-account --account-id ${1} --profile ${PROFILE_NAME} | jq -r .Account.Name)
            source "${PLUGIN_DIR}/awsrole" "arn:aws:iam::${1}:role/OrganizationAccountAccessRole" role
        else
            AWS_ACCOUNT=$(aws organizations list-accounts --profile ${PROFILE_NAME} | jq -r ".Accounts[] | select(.Name | contains(\"${1}\")) | .Id")
            if [ -z ${AWS_ACCOUNT} ]; then
                echo "Account not found"
            else
                export AWS_ROLE=$(aws organizations describe-account --account-id ${AWS_ACCOUNT} --profile ${PROFILE_NAME} | jq -r .Account.Name)
                source "${PLUGIN_DIR}/awsrole" "arn:aws:iam::${AWS_ACCOUNT}:role/OrganizationAccountAccessRole" role
            fi
        fi
    fi
}

function awsaccountid () {
    if [[ $1 =~ ^[0-9]+$ ]]; then
        echo "Please use awsaccountname [account_name] instead."
    else
        echo $(aws organizations list-accounts --profile default | jq -r ".Accounts[] | select(.Name | contains(\"${1}\")) | .Id")
    fi
}

function awsaccountname () {
    if [[ $1 =~ ^[0-9]+$ ]]; then
        echo $(aws organizations describe-account --account-id ${1} | jq -r .Account.Name)
    else
        echo "Please use awsaccountid [account_id] instead."
    fi
}

function getDb () {
    aws ssm get-parameter --name pgHost | jq -r '.Parameter.Value'
}

function getDbPassword () {
    aws secretsmanager get-secret-value --secret-id pgAccount | jq -r .SecretString | jq -r .password
}

# Note: Prompt integration is now handled by Starship
# See ~/.config/starship.toml for AWS context display configuration
