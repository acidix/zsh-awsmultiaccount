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

function _aws_do_assume_role() {
    # Backup current credentials if not already backed up
    if [[ -z "${_AWS_ACCESS_KEY_ID}" ]]; then
         if [[ -z "${AWS_ACCESS_KEY_ID}" ]]; then
            export _AWS_ACCESS_KEY_ID=$(aws configure get aws_access_key_id)
         else
            export _AWS_ACCESS_KEY_ID=${AWS_ACCESS_KEY_ID}
         fi
    fi
    
    if [[ -z "${_AWS_SECRET_ACCESS_KEY}" ]]; then
         if [[ -z "${AWS_SECRET_ACCESS_KEY}" ]]; then
            export _AWS_SECRET_ACCESS_KEY=$(aws configure get aws_secret_access_key)
         else
            export _AWS_SECRET_ACCESS_KEY=${AWS_SECRET_ACCESS_KEY}
         fi
    fi

    if [[ ${1} == "-r" ]]; then
         export AWS_ACCESS_KEY_ID=${_AWS_ACCESS_KEY_ID}
         export AWS_SECRET_ACCESS_KEY=${_AWS_SECRET_ACCESS_KEY}
         unset AWS_SESSION_TOKEN
    
         unset _AWS_ACCESS_KEY_ID _AWS_SECRET_ACCESS_KEY _AWS_SESSION_TOKEN
    else
         local role_arn=$1
         local role_session_name=$2
         
         # aws sts assume-role
         local temp_role=$(aws sts assume-role \
              --role-arn $role_arn \
              --role-session-name $role_session_name "${@:3}" \
              --duration-seconds 3600)
    
         if [ $? -eq 0 ]; then
              export AWS_ACCESS_KEY_ID=$(echo $temp_role | jq -r .Credentials.AccessKeyId)
              export AWS_SECRET_ACCESS_KEY=$(echo $temp_role | jq -r .Credentials.SecretAccessKey)
              export AWS_SESSION_TOKEN=$(echo $temp_role | jq -r .Credentials.SessionToken)
         else
              echo "Something went wrong."
         fi
    fi
}

function awsrole () {
    if [ -z ${1} ] ; then
        unset AWS_ACCESS_KEY_ID AWS_SESSION_TOKEN AWS_SECRET_ACCESS_KEY AWS_ROLE
    else
        # Determine which profile to use (current profile or default)
        local PROFILE_NAME="${AWS_PROFILE:-default}"
        
        if [[ $1 =~ ^[0-9]+$ ]]; then
            export AWS_ROLE=$(aws organizations describe-account --account-id ${1} --profile ${PROFILE_NAME} | jq -r .Account.Name)
            _aws_do_assume_role "arn:aws:iam::${1}:role/OrganizationAccountAccessRole" role
        else
            AWS_ACCOUNT=$(aws organizations list-accounts --profile ${PROFILE_NAME} | jq -r ".Accounts[] | select(.Name | contains(\"${1}\")) | .Id")
            if [ -z ${AWS_ACCOUNT} ]; then
                echo "Account not found"
            else
                export AWS_ROLE=$(aws organizations describe-account --account-id ${AWS_ACCOUNT} --profile ${PROFILE_NAME} | jq -r .Account.Name)
                _aws_do_assume_role "arn:aws:iam::${AWS_ACCOUNT}:role/OrganizationAccountAccessRole" role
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
