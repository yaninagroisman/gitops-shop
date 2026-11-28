// Runs once, when the data volume is empty (official image entrypoint), as
// the root user. Creates the application's own user: least privilege, only
// readWrite on the application database.
const fs = require('fs');
const password = fs.readFileSync('/mnt/secrets/mongodb-app-password', 'utf8').trim();

db.getSiblingDB('wizard_shop').createUser({
  user: 'shop-app',
  pwd: password,
  roles: [{ role: 'readWrite', db: 'wizard_shop' }],
});
print('Created user shop-app on wizard_shop');
