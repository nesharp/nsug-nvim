#!/usr/bin/env python3
"""
Benchmark script for nsug-server completion latency and quality.

Tests:
1. Single-file completion latency
2. Cross-file dependency completion
3. Partially written functions
4. Token throughput
"""

import json
import time
import statistics
import requests
from typing import List, Dict, Any
from dataclasses import dataclass
from concurrent.futures import ThreadPoolExecutor, as_completed


@dataclass
class BenchmarkResult:
    name: str
    latencies_ms: List[float]
    tokens_generated: List[int]
    success_count: int
    failure_count: int
    
    @property
    def avg_latency_ms(self) -> float:
        return statistics.mean(self.latencies_ms) if self.latencies_ms else 0
    
    @property
    def p50_latency_ms(self) -> float:
        return statistics.median(self.latencies_ms) if self.latencies_ms else 0
    
    @property
    def p95_latency_ms(self) -> float:
        if not self.latencies_ms:
            return 0
        sorted_latencies = sorted(self.latencies_ms)
        idx = int(len(sorted_latencies) * 0.95)
        return sorted_latencies[min(idx, len(sorted_latencies) - 1)]
    
    @property
    def p99_latency_ms(self) -> float:
        if not self.latencies_ms:
            return 0
        sorted_latencies = sorted(self.latencies_ms)
        idx = int(len(sorted_latencies) * 0.99)
        return sorted_latencies[min(idx, len(sorted_latencies) - 1)]
    
    @property
    def avg_tokens(self) -> float:
        return statistics.mean(self.tokens_generated) if self.tokens_generated else 0
    
    @property
    def success_rate(self) -> float:
        total = self.success_count + self.failure_count
        return (self.success_count / total * 100) if total > 0 else 0
    
    def print_report(self):
        print(f"\n{'='*60}")
        print(f"Benchmark: {self.name}")
        print(f"{'='*60}")
        print(f"Success rate: {self.success_rate:.1f}% ({self.success_count}/{self.success_count + self.failure_count})")
        print(f"Latency (ms):")
        print(f"  Average: {self.avg_latency_ms:.1f}")
        print(f"  P50:     {self.p50_latency_ms:.1f}")
        print(f"  P95:     {self.p95_latency_ms:.1f}")
        print(f"  P99:     {self.p99_latency_ms:.1f}")
        print(f"  Min:     {min(self.latencies_ms):.1f}" if self.latencies_ms else "  Min: N/A")
        print(f"  Max:     {max(self.latencies_ms):.1f}" if self.latencies_ms else "  Max: N/A")
        print(f"Tokens generated: {self.avg_tokens:.1f} avg")


class CompletionBenchmark:
    def __init__(self, base_url: str = "http://127.0.0.1:9123"):
        self.base_url = base_url
        self.session = requests.Session()
    
    def _make_request(self, payload: Dict[str, Any]) -> tuple[float, Dict[str, Any]]:
        """Make a completion request and return latency and response."""
        start = time.perf_counter()
        try:
            resp = self.session.post(
                f"{self.base_url}/complete",
                json=payload,
                timeout=30
            )
            latency_ms = (time.perf_counter() - start) * 1000
            if resp.status_code == 200:
                return latency_ms, resp.json()
            return latency_ms, {}
        except Exception as e:
            latency_ms = (time.perf_counter() - start) * 1000
            print(f"Request error: {e}")
            return latency_ms, {}
    
    def _count_tokens(self, text: str) -> int:
        """Rough token estimation (~4 chars per token)."""
        return len(text) // 4
    
    def run_single_file_completion(self, iterations: int = 10) -> BenchmarkResult:
        """Test simple single-file completions."""
        test_cases = [
            {
                "filepath": "/test/file.py",
                "cursor_line": 5,
                "cursor_col": 8,
                "prefix": "def calculate_sum(a, b):\n    ",
                "suffix": "\n    return result"
            },
            {
                "filepath": "/test/file.ts",
                "cursor_line": 10,
                "cursor_col": 12,
                "prefix": "function processData(data: string[]): ",
                "suffix": "\n}\n\nexport { processData };"
            },
            {
                "filepath": "/test/file.rs",
                "cursor_line": 15,
                "cursor_col": 4,
                "prefix": "impl User {\n    pub fn new(name: String) -> Self {\n        ",
                "suffix": "\n    }\n}"
            }
        ]
        
        latencies = []
        tokens = []
        success = 0
        failure = 0
        
        for i in range(iterations):
            test_case = test_cases[i % len(test_cases)]
            latency, response = self._make_request(test_case)
            latencies.append(latency)
            
            if response and response.get("completion"):
                success += 1
                tokens.append(self._count_tokens(response["completion"]))
            else:
                failure += 1
        
        return BenchmarkResult(
            name="Single-file completion",
            latencies_ms=latencies,
            tokens_generated=tokens,
            success_count=success,
            failure_count=failure
        )
    
    def run_context_completion(self, iterations: int = 10) -> BenchmarkResult:
        """Test completions that require context retrieval."""
        test_cases = [
            {
                "filepath": "/test/main.py",
                "cursor_line": 20,
                "cursor_col": 4,
                "prefix": "from utils import calculate_price\n\ndef main():\n    price = calculate_price(",
                "suffix": "\n    print(price)"
            },
            {
                "filepath": "/test/app.ts",
                "cursor_line": 15,
                "cursor_col": 8,
                "prefix": "import { UserService } from './services';\n\nasync function init() {\n    const user = ",
                "suffix": "\n    console.log(user);\n}"
            }
        ]
        
        latencies = []
        tokens = []
        success = 0
        failure = 0
        
        for i in range(iterations):
            test_case = test_cases[i % len(test_cases)]
            latency, response = self._make_request(test_case)
            latencies.append(latency)
            
            if response and response.get("completion"):
                success += 1
                tokens.append(self._count_tokens(response["completion"]))
                # Check if context was used
                if response.get("context_used"):
                    print(f"  [ctx] Used {len(response['context_used'])} context chunks")
            else:
                failure += 1
        
        return BenchmarkResult(
            name="Cross-file context completion",
            latencies_ms=latencies,
            tokens_generated=tokens,
            success_count=success,
            failure_count=failure
        )
    
    def run_partial_identifier_completion(self, iterations: int = 10) -> BenchmarkResult:
        """Test completions for partially typed identifiers."""
        test_cases = [
            {
                "filepath": "/test/file.js",
                "cursor_line": 5,
                "cursor_col": 5,
                "prefix": "cons",
                "suffix": ""
            },
            {
                "filepath": "/test/file.js",
                "cursor_line": 8,
                "cursor_col": 10,
                "prefix": "function getUserData() {\n    return fetch('/api/users').then(r => r.",
                "suffix": "());\n}"
            }
        ]
        
        latencies = []
        tokens = []
        success = 0
        failure = 0
        
        for i in range(iterations):
            test_case = test_cases[i % len(test_cases)]
            latency, response = self._make_request(test_case)
            latencies.append(latency)
            
            if response and response.get("completion"):
                success += 1
                tokens.append(self._count_tokens(response["completion"]))
            else:
                failure += 1
        
        return BenchmarkResult(
            name="Partial identifier completion",
            latencies_ms=latencies,
            tokens_generated=tokens,
            success_count=success,
            failure_count=failure
        )
    
    def run_concurrent_load_test(self, concurrency: int = 5, total_requests: int = 20) -> BenchmarkResult:
        """Test system under concurrent load."""
        payload = {
            "filepath": "/test/load_test.py",
            "cursor_line": 1,
            "cursor_col": 0,
            "prefix": "def hello_",
            "suffix": "():\n    pass"
        }
        
        latencies = []
        tokens = []
        success = 0
        failure = 0
        
        def make_request():
            return self._make_request(payload)
        
        with ThreadPoolExecutor(max_workers=concurrency) as executor:
            futures = [executor.submit(make_request) for _ in range(total_requests)]
            
            for future in as_completed(futures):
                latency, response = future.result()
                latencies.append(latency)
                
                if response and response.get("completion"):
                    success += 1
                    tokens.append(self._count_tokens(response["completion"]))
                else:
                    failure += 1
        
        return BenchmarkResult(
            name=f"Concurrent load ({concurrency} workers, {total_requests} requests)",
            latencies_ms=latencies,
            tokens_generated=tokens,
            success_count=success,
            failure_count=failure
        )
    
    def check_health(self) -> bool:
        """Check if server is healthy."""
        try:
            resp = self.session.get(f"{self.base_url}/health", timeout=5)
            if resp.status_code == 200:
                data = resp.json()
                print(f"Server status: {data.get('status', 'unknown')}")
                print(f"Adapter: {data.get('adapter', 'unknown')}")
                return True
        except Exception as e:
            print(f"Health check failed: {e}")
        return False


def main():
    import argparse
    parser = argparse.ArgumentParser(description="Benchmark nsug-server completion")
    parser.add_argument("--url", default="http://127.0.0.1:9123", help="Server URL")
    parser.add_argument("--iterations", type=int, default=10, help="Iterations per test")
    parser.add_argument("--load-test", action="store_true", help="Run load test")
    parser.add_argument("--concurrency", type=int, default=5, help="Load test concurrency")
    args = parser.parse_args()
    
    benchmark = CompletionBenchmark(args.url)
    
    print("="*60)
    print("nsug-server Completion Benchmark")
    print("="*60)
    
    if not benchmark.check_health():
        print("\nERROR: Server not available. Please start nsug-server first.")
        print(f"  Expected at: {args.url}")
        return 1
    
    print(f"\nRunning benchmarks with {args.iterations} iterations each...")
    print("(Target: <200ms for GPU, <2s for CPU)")
    
    # Run benchmarks
    results = []
    
    print("\n[1/3] Testing single-file completions...")
    results.append(benchmark.run_single_file_completion(args.iterations))
    
    print("\n[2/3] Testing cross-file context completions...")
    results.append(benchmark.run_context_completion(args.iterations))
    
    print("\n[3/3] Testing partial identifier completions...")
    results.append(benchmark.run_partial_identifier_completion(args.iterations))
    
    if args.load_test:
        print(f"\n[4/4] Running concurrent load test ({args.concurrency} workers)...")
        results.append(benchmark.run_concurrent_load_test(args.concurrency, args.iterations * 2))
    
    # Print summary
    print("\n" + "="*60)
    print("SUMMARY")
    print("="*60)
    
    all_passed = True
    for result in results:
        result.print_report()
        if result.avg_latency_ms > 2000:  # 2 seconds threshold
            all_passed = False
    
    print("\n" + "="*60)
    if all_passed:
        print("All benchmarks PASSED")
    else:
        print("Some benchmarks EXCEEDED latency thresholds")
    print("="*60)
    
    return 0 if all_passed else 1


if __name__ == "__main__":
    exit(main())
