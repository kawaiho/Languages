// --------------------------------------------------------------------------------------------------------------------------------
// Assert
//	このモジュールはアプリケーションの単体テストを記述するために使用され、 require('assert') でアクセスできます。
// --------------------------------------------------------------------------------------------------------------------------------

// --------------------------------------------------------------------------------------------------------------------------------
// Assert
//	このモジュールはアプリケーションの単体テストを記述するために使用され、 require('assert') でアクセスできます。
// --------------------------------------------------------------------------------------------------------------------------------
describe('AssertTest', function() {

	// assert.fail
	it('assert.fail ng', function(done) {
		// 1==2を検証
		assert.fail(1, 2, 'test1', '==');
		done();
	});

	it('assert.fail ng', function(done) {
		// 1==1を検証
		assert.fail(1, 1, 'test2', '==');
		done();
	});

	// assert.ok
	var a = 3;
	var b = 5;
	var c = '3';
	var d = '５';

	it('assert.ok ng', function(done) {
		// ''がtrueかどうかを検証
		assert.ok('', 'test1');
		done();
	});

	it('assert.ok ok', function(done) {
		// 'hoge'がtrueかどうかを検証
		assert.ok('hoge', 'test2');
		done();
	});

	// assert.equal
	it('assert.equal ok', function(done) {
		// 同じ値かどうかを検証
		assert.equal(a, a);
		done();
	});
	it('assert.equal ng', function(done) {
		// 同じ値かどうかを検証
		assert.equal(a, b);
		done();
	});

	// assert.notEqual
	it('assert.notEqual ng', function(done) {
		// 異なる値かどうかを検証
		assert.notEqual(a, a, 'test1');
		done();
	});
	it('assert.notEqual ok', function(done) {
		// 異なる値かどうかを検証
		assert.notEqual(a, b, 'test2');
		done();
	});

	// assert.deepEqual
	it('assert.deepEqual ok', function(done) {
		assert.deepEqual(a, a, 'test1');
		done();
	});
	it('assert.deepEqual ng', function(done) {
		assert.deepEqual(a, b, 'test2');
		done();
	});

	// assert.strictEqual
	it('assert.strictEqual ok', function(done) {
		assert.strictEqual(a, a, 'test1');
		done();
	});
	it('assert.strictEqual ng', function(done) {
		assert.strictEqual(a, c, 'test2');
		done();
	});
	it('assert.equal ok', function(done) {
		assert.equal(a, c, 'test3');
		done();
	});
	it('assert.equal ng', function(done) {
		assert.equal(b, d, 'test4');
		done();
	});

	// assert.throws
	it('assert.throws ok1', function(done) {
		// 例外エラーが発生する事を検証
		assert.throws(test1, Error);
		done();
	});
	it('assert.throws ng1', function(done) {
		// 例外エラーが発生する事を検証
		assert.throws(test2, Error);
		done();
	});
	it('assert.throws 正規表現 ok2', function(done) {
		// 例外エラーが発生して、エラーメッセージが一致するかどうかを検証
		assert.throws(test1, /sectNo must be 0 to 99999/);
		done();
	});
	it('assert.throws 正規表現 ng2', function(done) {
		// 例外エラーが発生して、エラーメッセージが一致するかどうかを検証
		assert.throws(test1, /sectNo must be 0 to 11111/);
		done();
	});
	it('assert.throws 正規表現 ng3', function(done) {
		// 例外エラーが発生して、エラーメッセージが一致するかどうかを検証
		assert.throws(test2, /piyo/);
		done();
	});

	// assert.doesNotThrow
	it('assert.doesNotThrow ng1', function(done) {
		// 例外エラーが発生しない事を検証
		assert.doesNotThrow(test1, Error);
		done();
	});
	it('assert.doesNotThrow ok1', function(done) {
		// 例外エラーが発生しない事を検証
		assert.doesNotThrow(test2, Error);
		done();
	});

	// assert.ifError
	it('assert.ifError ok1', function(done) {
		// falseである事を検証
		assert.ifError(false);
		done();
	});
	it('assert.ifError ok2', function(done) {
		// falseである事を検証
		assert.ifError();
		done();
	});
	it('assert.ifError ng1', function(done) {
		// falseである事を検証
		assert.ifError(true);
		done();
	});
	it('assert.ifError ng2', function(done) {
		// falseである事を検証
		assert.ifError('test');
		done();
	});

	function test1() {
		throw new Error("sectNo must be 0 to 99999");
	}
	function test2() {
		return 'piyo';
	}
});
