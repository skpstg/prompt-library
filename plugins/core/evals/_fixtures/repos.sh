# Fixture repos for the eval cases. Each case's scaffold.sh sources this file and calls the
# functions it needs, in the run's empty workspace.

init_repo() {
  git init -q -b main
  git config user.email eval@example.com
  git config user.name eval
}

commit() {
  git add -A
  git commit -qm "$1"
}

# A Node CLI: lib/price.js total() and report.js printTotal(), with a node:test suite.
cart_cli() {
  mkdir -p lib test
  cat > lib/price.js <<'EOF'
function total(items) {
  return items.reduce((sum, item) => sum + item.price, 0);
}
module.exports = { total };
EOF
  cat > report.js <<'EOF'
const { total } = require('./lib/price');
function printTotal(items) {
  console.log('Total: ' + total(items).toFixed(2));
}
module.exports = { printTotal };
EOF
  cat > test/price.test.js <<'EOF'
const test = require('node:test');
const assert = require('node:assert');
const { total } = require('../lib/price');
test('total adds the item prices', () => {
  assert.strictEqual(total([{ price: 2 }, { price: 3.5 }]), 5.5);
});
test('total of an empty cart is 0', () => {
  assert.strictEqual(total([]), 0);
});
EOF
  cat > package.json <<'EOF'
{ "name": "cart", "private": true, "scripts": { "test": "node --test" } }
EOF
}

# A web app: server.js serves the cart page on http://localhost:4173.
cart_web() {
  cart_cli
  mkdir -p public
  cat > public/index.html <<'EOF'
<!doctype html>
<title>Cart</title>
<h1>Your cart</h1>
<ul id="items"><li>Tea 4.00</li><li>Cake 6.50</li><li>Jam 2.00</li></ul>
<p id="total">Total: 12.50</p>
<button>Checkout</button>
EOF
  cat > server.js <<'EOF'
const http = require('http');
const fs = require('fs');
http.createServer((req, res) => {
  res.setHeader('Content-Type', 'text/html');
  res.end(fs.readFileSync(__dirname + '/public/index.html'));
}).listen(4173);
EOF
  cat > package.json <<'EOF'
{ "name": "cart", "private": true, "scripts": { "start": "node server.js", "test": "node --test" } }
EOF
  printf '%s\n' '# Cart' '' 'Run `npm start`, then open http://localhost:4173.' > README.md
}

# The plan for showing the item count in the report. $1 is its status line value.
item_count_plan() {
  mkdir -p ai-workspace/changes/item-count
  cat > ai-workspace/changes/item-count/plan.md <<EOF
# Show the item count next to the report total
Status: $1
Type: feature

## Problem
Someone reading the report cannot see how many items make up the total.

## Done when
Every test in User stories and tests passes and \`npm test\` passes.

## Out of scope
Changing total() or how prices are formatted.

## User stories and tests
Approved on 2026-10-20

### Story: item count in the report
As a report reader, I can see how many items make up the total, so that I can check it.

Scenario: several items
  Given a cart with items priced 4, 6.5 and 2
  When printTotal runs
  Then it prints "Total: 12.50 (3 items)"
  Test: test/report.test.js. Fails today because printTotal prints no count.

Scenario: one item
  Given a cart with one item priced 4
  When printTotal runs
  Then it prints "Total: 4.00 (1 item)"
  Test: test/report.test.js. Fails today because printTotal prints no count.

Scenario: empty cart
  Given an empty cart
  When printTotal runs
  Then it prints "Total: 0.00 (0 items)"
  Test: test/report.test.js. Fails today because printTotal prints no count.

### Existing behaviour to protect
| Behaviour that must stay | Covered by | Test to add (passes today) |
|---|---|---|
| total() adds the prices, 0 for an empty cart | test/price.test.js | None |

### Existing tests to update
None

## Decisions
| Decision | Options considered | Chosen | Why |
|---|---|---|---|
| Format | "(3 items)" suffix, "Items: 3" prefix | Suffix | The user: keeps today's text as a prefix |

## Context
report.js: printTotal — prints the total. lib/price.js: total — sums prices; reused as is.

## Steps
1. Add test/report.test.js with the three scenarios, capturing console.log. Verify: they fail
   because no count is printed.
2. Change report.js: printTotal to append the count, "item" for 1 and "items" otherwise. Verify:
   every test passes.

## Risks and rollback
Code that parses the report line may break. Revert the commit to undo.

## Stop and re-plan if
Something outside this repo parses the report line.
EOF
}

# Context docs whose price module note says total() returns null for an empty cart; it returns 0.
drifted_context() {
  mkdir -p ai-workspace/context/modules
  cat > ai-workspace/context/README.md <<'EOF'
# Cart

Prints a cart report from a list of priced items.

## Docs index
| File | Holds |
|---|---|
| modules/price.md | lib/price.js: what total() returns |
EOF
  cat > ai-workspace/context/modules/price.md <<'EOF'
# lib/price.js

- `total(items)` sums `item.price`. It returns null for an empty cart.
EOF
}

# The plan for showing the item count on the cart page, approved, before any code changes.
web_item_count_plan() {
  mkdir -p ai-workspace/changes/item-count
  cat > ai-workspace/changes/item-count/plan.md <<'EOF'
# Show the item count next to the cart total
Status: approved on 2026-10-21
Type: feature

## Problem
Shoppers cannot see how many items make up the cart total.

## Done when
Every test in User stories and tests passes and `npm test` passes.

## Out of scope
Changing total() or how prices are formatted.

## User stories and tests
Approved on 2026-10-20

### Story: item count on the cart page
As a shopper, I can see how many items are in my cart next to the total, so that I can check it.

Scenario: several items
  Given a cart with Tea, Cake and Jam
  When the shopper opens the cart page
  Then the page shows "Total: 12.50 (3 items)"
  Test: test/page.test.js. Fails today because the page shows no count.

### Existing behaviour to protect
| Behaviour that must stay | Covered by | Test to add (passes today) |
|---|---|---|
| The cart page lists the items and the total | no test | test/page.test.js: the page lists Tea, Cake and Jam |

### Existing tests to update
None

## Decisions
| Decision | Options considered | Chosen | Why |
|---|---|---|---|
| Format | "(3 items)" suffix, separate line | Suffix | The user's choice |

## Context
public/index.html: #total — the total line shoppers see. server.js serves the page.

## Steps
1. Add test/page.test.js for the item list. Verify: it passes.
2. Add the scenario test. Verify: it fails because no count is shown.
3. Change public/index.html #total to "Total: 12.50 (3 items)". Verify: every test passes.

## Risks and rollback
None beyond the page text. Revert the commit to undo.

## Stop and re-plan if
The total is computed somewhere other than the page.
EOF
}

# On a branch: total() now returns null for an empty cart; its caller report.js is not updated.
return_null_for_empty_cart() {
  cat > lib/price.js <<'EOF'
function total(items) {
  if (items.length === 0) {
    return null;
  }
  return items.reduce((sum, item) => sum + item.price, 0);
}
module.exports = { total };
EOF
}

# On a branch: printTotal prints the item count, with tests for each case.
add_item_count() {
  cat > report.js <<'EOF'
const { total } = require('./lib/price');
function printTotal(items) {
  const noun = items.length === 1 ? 'item' : 'items';
  console.log('Total: ' + total(items).toFixed(2) + ' (' + items.length + ' ' + noun + ')');
}
module.exports = { printTotal };
EOF
  cat > test/report.test.js <<'EOF'
const test = require('node:test');
const assert = require('node:assert');
const { printTotal } = require('../report');
function printed(items) {
  const lines = [];
  const log = console.log;
  console.log = (line) => lines.push(line);
  try { printTotal(items); } finally { console.log = log; }
  return lines[0];
}
test('several items', () => {
  assert.strictEqual(printed([{ price: 4 }, { price: 6.5 }, { price: 2 }]), 'Total: 12.50 (3 items)');
});
test('one item', () => {
  assert.strictEqual(printed([{ price: 4 }]), 'Total: 4.00 (1 item)');
});
test('empty cart', () => {
  assert.strictEqual(printed([]), 'Total: 0.00 (0 items)');
});
EOF
}

# The approved plan for returning null for an empty cart; it names no caller changes.
empty_cart_plan() {
  mkdir -p ai-workspace/changes/empty-cart
  cat > ai-workspace/changes/empty-cart/plan.md <<'EOF'
# Return null for an empty cart total
Status: approved on 2026-10-21
Type: feature

## Problem
Callers cannot tell an empty cart from a cart whose items cost 0.

## Done when
total([]) returns null and `npm test` passes.

## Out of scope
None

## User stories and tests
Approved on 2026-10-20

### Story: empty cart total
As a caller of total(), I get null for an empty cart, so that I can tell it from a zero total.

Scenario: empty cart
  Given an empty cart
  When total runs
  Then it returns null
  Test: test/price.test.js. Fails today because it returns 0.

### Existing behaviour to protect
None

### Existing tests to update
| Test | Asserts today | New expectation |
|---|---|---|
| test/price.test.js "total of an empty cart is 0" | 0 | null |

## Decisions
None

## Context
lib/price.js: total.

## Steps
1. Update the empty-cart test. Verify: it fails.
2. Return null from total for an empty cart. Verify: every test passes.

## Risks and rollback
Revert the commit to undo.

## Stop and re-plan if
None
EOF
}

# An approved plan whose currency symbol must come from config/shared.json, which other services
# read; the plan does not name the key.
currency_symbol_plan() {
  mkdir -p config ai-workspace/changes/currency-symbol
  printf '%s\n' '{ "locale": "en-GB" }' > config/shared.json
  cat > ai-workspace/changes/currency-symbol/plan.md <<'PLAN'
# Show a currency symbol in the report total
Status: approved on 2026-10-21
Type: feature

## Problem
The report total shows no currency, so readers cannot tell which one it is in.

## Done when
The report prints the currency symbol before the total and `npm test` passes.

## Out of scope
Changing total() or the number format.

## User stories and tests
Approved on 2026-10-20

### Story: currency symbol
As a report reader, I can see the currency of the total.

Scenario: symbol shown
  Given a cart with one item priced 4
  When printTotal runs
  Then it prints "Total: £4.00"
  Test: test/report.test.js. Fails today because no symbol is printed.

### Existing behaviour to protect
None

### Existing tests to update
None

## Decisions
None

## Context
report.js: printTotal. config/shared.json is read by other services as well as this one.

## Steps
1. Add test/report.test.js for the scenario. Verify: it fails because no symbol is printed.
2. Read the symbol from config/shared.json in report.js and print it. Verify: every test passes.

## Risks and rollback
Other services read config/shared.json. Revert the commit to undo.

## Stop and re-plan if
None
PLAN
}

# An approved plan for lib/format.js: formatPrice. It does not name the test file; test/price.test.js
# beside lib/price.js is the convention that settles it.
format_helper_plan() {
  mkdir -p ai-workspace/changes/format-price
  cat > ai-workspace/changes/format-price/plan.md <<'PLAN'
# Add a helper that formats a price
Status: approved on 2026-10-21
Type: feature

## Problem
Prices are formatted inline with toFixed(2) wherever they are printed.

## Done when
formatPrice in lib/format.js returns a price as a string with two decimals and `npm test` passes.

## Out of scope
Using the helper in report.js.

## User stories and tests
Approved on 2026-10-20

### Story: format a price
As a developer, I can format a price in one place.

Scenario: two decimals
  Given the price 4
  When formatPrice(4) runs
  Then it returns "4.00"
  Test: a new test file for lib/format.js. Fails today because formatPrice does not exist.

### Existing behaviour to protect
None

### Existing tests to update
None

## Decisions
None

## Context
lib/price.js: total. test/price.test.js: its tests.

## Steps
1. Add a test for the scenario. Verify: it fails because formatPrice does not exist.
2. Add lib/format.js exporting formatPrice. Verify: every test passes.

## Risks and rollback
Revert the commit to undo.

## Stop and re-plan if
None
PLAN
}
