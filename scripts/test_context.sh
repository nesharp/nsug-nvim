#!/usr/bin/env bash
# Test script to verify context is being used in completions

set -e

SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(cd -- "$SCRIPT_DIR/.." && pwd)

echo "=== Testing nsug-server context retrieval ==="
echo ""

# Build the server
echo "1. Building server..."
cd "$REPO_ROOT/server"
cargo build --release 2>/dev/null || cargo build

# Create test workspace
TEST_DIR=$(mktemp -d)
echo "2. Created test workspace: $TEST_DIR"

# Create test files
cat > "$TEST_DIR/calculator.rs" << 'EOF'
pub struct Calculator {
    result: f64,
}

impl Calculator {
    pub fn new() -> Self {
        Self { result: 0.0 }
    }
    
    pub fn add(&mut self, value: f64) -> &mut Self {
        self.result += value;
        self
    }
    
    pub fn multiply(&mut self, value: f64) -> &mut Self {
        self.result *= value;
        self
    }
    
    pub fn get_result(&self) -> f64 {
        self.result
    }
}

fn main() {
    let mut calc = Calculator::new();
    let result = calc.add(5.0).multiply(2.0).get_result();
    println!("Result: {}", result);
}
EOF

cat > "$TEST_DIR/main.rs" << 'EOF'
use calculator::Calculator;

fn main() {
    let mut calc = Calculator::new();
    // Cursor will be here
    
}
EOF

echo "3. Created test files:"
ls -la "$TEST_DIR"

# Start server in background
echo ""
echo "4. Starting nsug-server..."
./target/debug/nsug-server --port 9123 &
SERVER_PID=$!
sleep 2

# Check if server is running
if ! kill -0 $SERVER_PID 2>/dev/null; then
    echo "ERROR: Server failed to start"
    exit 1
fi

echo "   Server started (PID: $SERVER_PID)"

# Test health endpoint
echo ""
echo "5. Testing health endpoint..."
curl -s http://localhost:9123/health | jq .

# Test completion with context
echo ""
echo "6. Testing completion with context..."
echo "   Sending request with prefix containing 'calc.add'..."

# Create completion request
REQUEST=$(cat <<EOF
{
  "filepath": "$TEST_DIR/main.rs",
  "cursor_line": 5,
  "cursor_col": 4,
  "prefix": "fn main() {\n    let mut calc = Calculator::new();\n    calc.",
  "suffix": "\n}",
  "workspace_root": "$TEST_DIR"
}
EOF
)

echo "   Request:"
echo "$REQUEST" | jq .
echo ""

# Send request and capture response
echo "   Sending request..."
RESPONSE=$(curl -s -X POST http://localhost:9123/complete \
  -H "Content-Type: application/json" \
  -d "$REQUEST")

echo "   Response:"
echo "$RESPONSE" | jq .

# Check if context_used is populated
CONTEXT_COUNT=$(echo "$RESPONSE" | jq '.context_used | length')
echo ""
echo "   Context chunks used: $CONTEXT_COUNT"

if [ "$CONTEXT_COUNT" -gt 0 ]; then
    echo "   ✅ SUCCESS: Context is being retrieved and used!"
    echo ""
    echo "   Context chunks:"
    echo "$RESPONSE" | jq '.context_used[] | {file: .file_path, symbol: .symbol_name, type: .chunk_type}'
else
    echo "   ⚠️  WARNING: No context chunks retrieved"
    echo "   This might be because:"
    echo "   - The database is empty (files not indexed yet)"
    echo "   - No relevant chunks found"
    echo "   - Indexing hasn't completed"
fi

# Cleanup
echo ""
echo "7. Cleaning up..."
kill $SERVER_PID 2>/dev/null || true
rm -rf "$TEST_DIR"

echo ""
echo "=== Test complete ==="
