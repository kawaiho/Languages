// ConsoleApplication1.cpp : メイン プロジェクト ファイルです。

#include "stdafx.h"
#include "sample.h"
#include <iostream>
#include <string.h>
#include <stdio.h>
#include <string>
#include <random>
#include <map>
#include <process.h>
#include <algorithm>
#include <locale.h>
#include <tchar.h>
#include <wchar.h>
#include <locale>	// ロケール関連
#include <clocale>	// Cのロケール関連


// マクロの定義
#define ARRAY_LENGTH(array) (sizeof(array) / sizeof(array[0]))

using namespace System;
using namespace std;

// 関数定義
void setValue();
void charTest();
void memoryTest();
void basicTest();
void mathTest();
void loopTest();
void classTest();
void stringTest();
void stringTestJp();
void convertTest();
void typeTest();
void arrayTest();
void outputTest();

//int main(array<System::String ^> ^args)
int main()
{
	// 代入
	setValue();

	// キャラ型
	//charTest();

	// メモリ
	//memoryTest();

	// 基本
	//basicTest();

	// 数学
	//mathTest();

	// ループ処理
	//loopTest();

	// クラス
	//classTest();

	// 文字列操作
	//stringTest();
	//stringTestJp();

	// 変換
	//convertTest();

	// 型
	//typeTest();

	// 配列
	//arrayTest();

	// 値の確認
	//outputTest();

	// キー入力で終了
	//rewind(stdin), getchar();

	return 0;
}

// --------------------------------------------------------
// 代入
// --------------------------------------------------------
void setValue()
{

	// ------------------------------------------
	// char*
	// ------------------------------------------
	const char * c2 = "123";
	char szBuffer[256];
	char* buf2 = szBuffer;
	for (size_t i = 0; i < strlen(c2); i++)
	{
		buf2[i] = c2[i];
	}

	// ------------------------------------------
	// 文字列(char)
	// ------------------------------------------
	char char2[] = "あabc";
	char char1[1] = {};

	strcpy(char1, char2);
	std::cout << "char1 = " << char1 << std::endl;

	// ------------------------------------------
	// 数字
	// ------------------------------------------
	int int1 = 999;
	int int2; // 省略時は0が初期値
	int2 = int1;
	std::cout << "int2 = " << int2 << std::endl;

	// ------------------------------------------
	// 文字列(wchar_t)
	// ------------------------------------------
	wchar_t wchar_t2[] = L"あabc";
	wchar_t wchar_t1[100] = {};

	//wchar_t1[100] = (wchar_t)wchar_t2;

	std::cout << "wchar_t1 = " << wchar_t2 << std::endl;
	std::cout << "wchar_t1 = " << wchar_t1 << std::endl;

	for (size_t i = 0; i < wcslen(wchar_t2); i++)
	{
		wchar_t1[i] = wchar_t2[i];
		std::cout << "wchar_t1[i] = " << wchar_t1[i] << std::endl;
	}



	//wchar_t* wchar_t3 = L"あabc";
	//wchar_t* wchar_t4;
	//wchar_t4 = wchar_t3;
	//std::cout << "wchar_t4 = " << *wchar_t4 << std::endl;




	//// wchar_t*
	//wchar_t * a1;
	//const wchar_t * a2 = L"あa";

	//a1 = (wchar_t *)a2;

	//std::cout << "a1 = " << a1 << std::endl;
	//std::cout << "*a1 = " << *a1 << std::endl;
	//std::cout << "a1 = " << a1[0] << std::endl;
	//std::cout << "a1 = " << a1[1] << std::endl;

	//// wchar_t
	//wchar_t buf1;
	//wchar_t buf2 = (wchar_t)"あa";

	//buf1 = buf2;

	//std::cout << "buf1 = " << buf1 << std::endl;

}


// --------------------------------------------------------
// 
// --------------------------------------------------------
void charTest()
{
	// 適当な文字列変数
	string	str("char");
	wstring	wstr(L"wchar_t");

	// ロケールを表示する関数
	auto DispLocale = []() {
		string locstr = std::locale().c_str();
		if (locstr == "C") {
			locstr += "（初期値です）";
		}
		cout << "現在のロケールは、" << locstr << endl << endl;
	};

	// 現在のロケール設定を表示
	DispLocale();

	// char文字の出力
	cout << str << "　char(string)は特に設定なしで表示できる" << endl << endl;

	// wchar_t文字の出力
	cout << "ロケールの設定なしでwcoutすると強制的にwcoutの処理が打ち切られる？" << endl << endl;
	wcout << wstr + L"　日本語が表示される！" << endl << endl;
	// wcout << wstr2 + L"日本語は表示されない" << endl;

	// ロケールの設定
	cout << "ロケールの設定を変更します" << endl << endl;
	locale::global(locale(""));	// ""でシステムのデフォルトになるそうです
								// もしくは、
								//locale::global(locale("japanese"));
								// かつ、WindowsAPIを使うなら
								//setlocale(LC_ALL,"japanese");

								// 変更されたロケール設定を表示
	DispLocale();

	// wchar_t(wstring)は設定すると表示できる
	wcout << wstr + L"　日本語が表示される！" << endl << endl;

	std::locale::global(std::locale(""));
	wcout << wstr + L"　日本語が表示される！" << endl << endl;
}

// --------------------------------------------------------
// メモリ
// --------------------------------------------------------
void memoryTest()
{
	//int  a;
	//char b[10];
	//printf("a    : %d\nb    : %d\nmain : %d\n", &a, b, main);

	//char c;
	//char* p1;

	//p1 = &c;
	//cout << " p1 = " << (unsigned int)p1 << endl
	//	<< "&c = " << (unsigned int)&c << endl;

	int  a;
	int* p = &a;

	a = 99;
	cout << "  a = " << a   << endl; // aの実体
	cout << " &a = " << &a  << endl; // aのアドレス
	cout << "  p = " << p   << endl; // aのアドレス
	cout << " *p = " << *p  << endl; // aの実体
	cout << "*&a = " << *&a << endl; // aの実体

	*p = 100;
	cout << " a = " << a << endl;  // aの実体
	cout << "*p = " << *p << endl; // aの実体

	*&a = 101;
	cout << " a = " << a << endl;  // aの実体
	cout << "*p = " << *p << endl; // aの実体

								   // char 型ポインター
	const char* char_ptr = "DNA";
	cout << "  char_ptr = " << char_ptr << endl;  // cの実体
	cout << " &char_ptr = " << &char_ptr << endl; // cのアドレス


}


// --------------------------------------------------------
// 基本
// --------------------------------------------------------
void basicTest()
{
	cout << "■文字コード" << endl;
	cout << "「0」にふられた番号は " << (int)(unsigned char)'0' << endl;
	cout << "「あ」にふられた番号は " << 'あ' << endl;

	cout << "■文字列の扱い方" << endl;
	char szHello[] = "こんにちは";

	for (int i = 0; i < ARRAY_LENGTH(szHello); i++)
	{
		cout << (int)(unsigned char)szHello[i] << ", ";
	}
	cout << endl;

	for (int i = 0; i < strlen(szHello); i++)
	{
		cout << (int)(unsigned char)szHello[i] << ", ";
	}
	cout << endl;

	cout << "■文字列の扱い方２" << endl;
	string strHello = "こんにちは";
	cout << strHello[0] << ", ";
	cout << strHello[1] << ", ";
	//for (int i = 0; i < strHello.size; i++)
	//{
	//	cout << strHello[i] << ", ";
	//}
	cout << "" << endl;

	cout << "■文字列をいじろう" << endl;
	int x = 3;
	int y = 10;
	char szResult[50];

	sprintf(szResult, "f(%d, %d) = %d", x, y, 2 * x + y);
	cout << szResult << endl;



	int nValues[] = {
		12, 56, 23, 93, 84, 45, 77, 87, 100, 45,
	};

	int i, nSum;

	for (i = nSum = 0; i < 10; i++)
		nSum += nValues[i];


	cout << "平均値 : "
		<< nSum << endl;
}

// --------------------------------------------------------
// 数学
// --------------------------------------------------------
void mathTest()
{
	std::random_device rnd;     // 非決定的な乱数生成器
	for (int i = 0; i < 10; ++i) {
		std::cout << std::hex << rnd() << "\n";
	}
	return;
}

// --------------------------------------------------------
// ループ処理
// --------------------------------------------------------
void loopTest()
{
	std::cout << "for文" << std::endl;

	std::string str1 = "ABCDE";

	std::cout << "□文字列" << std::endl;
	for (int i = 0; i < str1.size(); i++)
	{
		std::cout << i << ":" << str1[i] << std::endl;
	}

	string arr[3] = { "a", "b", "c" };
	
	for (int i = 0; i < ARRAY_LENGTH(arr); i++)
	{
		std::cout << i << ":" << arr[i] << std::endl;
	}

	std::cout << "foreach文" << std::endl;
	int i = 0;
	for (string x : arr) {
		i += 1;
		std::cout << i << ":" << x << std::endl;
	}

	std::cout << "break; continue" << std::endl;
	int intArr[] = { 10, 20, 30, 40, 50 };

	for (int i = 0; i < ARRAY_LENGTH(intArr); i++)
	{
		if (intArr[i] == 20)
		{
			continue;
		}
		else if (intArr[i] == 40)
		{
			break;
		}

		std::cout << i << ":" << intArr[i] << std::endl;
	}

}

// --------------------------------------------------------
// クラス
// --------------------------------------------------------
void classTest()
{
	CSample obj;  // CSampleをインスタンス化
	int num;

	cout << "整数を入力して下さい:" << endl;
	cin >> num;

	obj.set(num);  // CSampleのメンバ変数をセット
	cout << "入力された値は:" << obj.get() << endl;  // メンバ変数の値を出力
}

// --------------------------------------------------------
// 文字列操作
// --------------------------------------------------------
void stringTest()
{
	// 文字列へのアクセス
	std::string seq1 = "ABC";
	std::cout << seq1 << std::endl;
	std::cout << seq1[0] << std::endl;
	std::cout << seq1[1] << std::endl;

	// 文字列の長さ
	std::string seq2 = "DEF";
	int seq_len = seq2.size();
	std::cout << seq_len << std::endl;

	// 文字列の結合
	std::string exon_1 = "A";
	std::string exon_2 = "B";
	std::string exon_3 = "C";
	std::string mRNA = exon_1 + exon_2 + exon_3;
	std::cout << mRNA << std::endl;

	// 文字列の検索
	std::string seq3 = "CGTATACAAACCGGAGCGAAAAC";

	std::string::size_type trip_A_1 = seq3.find("AAA");
	if (trip_A_1 != std::string::npos) {
		std::cout << trip_A_1 << std::endl;
		// 7
	}
	else {
		std::cout << "AAA not found." << std::endl;
	}

	std::string::size_type trip_A_2 = seq3.rfind("AAA");
	if (trip_A_1 != std::string::npos) {
		std::cout << trip_A_2 << std::endl;
		// 19
	}
	else {
		std::cout << "AAA not found." << std::endl;
	}

	// 文字列の置換
	// ABC→12345に置換
	std::string seq4 = "ABCDEFGHI";
	seq4.replace(0, 3, "12345"); // 1文字目から3文字目までを置換
	std::cout << seq4 << std::endl;
	// 12345DEFGHI

	// 文字列の抜き出し
	std::string seq5 = "ABCDEFGHI";
	std::cout << seq5.substr(2, 3) << std::endl; // 3文字目から3文字
	// CDE

}

// --------------------------------------------------------
// 文字列操作（日本語）
// --------------------------------------------------------
void stringTestJp()
{
	// 文字列へのアクセス
	std::string seq1 = "あabいうえお";
	std::cout << seq1[0] << std::endl;
	std::cout << seq1[1] << std::endl;
	std::cout << seq1[2] << std::endl;
	std::cout << seq1[3] << std::endl;

	// 文字列の長さ
	std::string seq2 = "かきくけこ";
	int seq_len = seq2.size();
	std::cout << seq_len << std::endl;

	// 文字列の結合
	std::string exon_1 = "さ";
	std::string exon_2 = "し";
	std::string exon_3 = "a";
	std::string mRNA = exon_1 + exon_2 + exon_3;
	std::cout << mRNA << std::endl;

	// 文字列の検索
	std::string seq3 = "あいうえお";

	std::string::size_type trip_A_1 = seq3.find("う");
	if (trip_A_1 != std::string::npos) {
		std::cout << trip_A_1 << std::endl;
		// 7
	}
	else {
		std::cout << "う not found." << std::endl;
	}

	std::string::size_type trip_A_2 = seq3.rfind("う");
	if (trip_A_1 != std::string::npos) {
		std::cout << trip_A_2 << std::endl;
		// 19
	}
	else {
		std::cout << "AAA not found." << std::endl;
	}

	// 文字列の置換
	// いう→井宇に置換
	std::string seq4 = "あいうえお";
	seq4.replace(2, 4, "井宇");
	std::cout << seq4 << std::endl;

}

// --------------------------------------------------------
// 変換
// --------------------------------------------------------
void convertTest()
{
	// arr[]→string
	char arr[] = "ABC";
	std::string str1(arr, sizeof(arr) / sizeof(arr[0]));
	std::cout << str1 << std::endl;

	// char*→string
	const char* char_ptr = "DEF";
	std::string str2 = std::string(char_ptr);
	std::cout << str2 << std::endl;

	// string→char*
	std::string itemValue = "GHI";
	const char* buf;
	buf = itemValue.c_str();
	std::cout << buf << std::endl;


}

// --------------------------------------------------------
// 型
// --------------------------------------------------------
void typeTest()
{
	// ------------------------------------------
	// bool型
	// ------------------------------------------
	Console::WriteLine("bool型");
	bool b1; // 初期値はfalse
	bool b2 = true;
	Console::WriteLine(b1);
	Console::WriteLine(b2);

	// ------------------------------------------
	// int型
	// ------------------------------------------
	Console::WriteLine("int型");
	int intA = 10;
	int intB = 20;
	int intC = intA + intB;
	Console::WriteLine(intC);

	// ------------------------------------------
	// double型
	// ------------------------------------------
	Console::WriteLine("double型");
	double decA;
	double decB = 12.345;
	double decC = -6.78;
	Console::WriteLine(decA);
	Console::WriteLine(decB);
	Console::WriteLine(decC);

	// ------------------------------------------
	// char 型
	// ------------------------------------------
	Console::WriteLine("char型");
	char a = 'D';
	char char1[] = "DNA";

	printf("%c\n", a);
	printf("%s\n", char1);
	printf("%lu\n", sizeof(char1));

	// ------------------------------------------
	// char 型ポインター
	// ------------------------------------------
	Console::WriteLine("char 型ポインター");
	const char* char_ptr = "DNA";
	printf("%s\n", char_ptr);

	// ------------------------------------------
	// string 型
	// ------------------------------------------
	Console::WriteLine("string型");
	std::string str1 = "あいうえお";
	std::string str2 = "abc";
	std::string str3 = str1 + str2;
	std::cout << str3 << std::endl;

	// ------------------------------------------
	// 文字列(wchar_t)
	// ------------------------------------------
	Console::WriteLine("wchar_t型");
	wchar_t wchar_t2[] = _T("T ワイド文字列");
	wchar_t wchar_t3[] = L"L ワイド文字列";
	wchar_t wchar_t1[100] = {};

	// 以下出力できず
	//wprintf(L"%s\n", wchar_t2);
	//wprintf(L"%s\n", wchar_t3);
	//std::cout << wchar_t2 << std::endl;
	//Console::WriteLine(wchar_t2);

}

// --------------------------------------------------------
// 配列
// --------------------------------------------------------
void arrayTest()
{
	// 配列
	int arr1[10] = { 10, 9, 8, 7, 6, 5, 4, 3, 2, 1 };
	int arr2[] = { 1, 2, 3, 4 };
	string arr3[3] = { "a", "b", "c" };
	string arr4[3];
	arr4[0] = "a2";
	arr4[1] = "b2";
	arr4[2] = "c2";

	// 配列の要素
	std::cout << "配列の要素" << std::endl;
	std::cout << arr1[0] << std::endl;
	std::cout << arr2[0] << std::endl;
	std::cout << arr3[0] << std::endl;
	std::cout << arr4[0] << std::endl << std::endl;

	// 配列の要素数（マクロで定義）
	std::cout << "配列の要素数" << std::endl;
	std::cout << ARRAY_LENGTH(arr1) << std::endl;
	std::cout << ARRAY_LENGTH(arr2) << std::endl;
	std::cout << ARRAY_LENGTH(arr3) << std::endl;
	std::cout << ARRAY_LENGTH(arr4) << std::endl;

	// map
	map<string, int> mp;
	mp["a"] = 10;
	mp["b"] = 20;
	mp["c"] = 30;

	std::cout << "map" << std::endl;
	for (pair<string, int> p : mp) {
		cout << p.first << " " << p.second << endl;
	}

	// 一番小さい要素のアドレス
	std::cout << "一番小さい要素" << std::endl;
	cout << *min_element(arr1, arr1 + ARRAY_LENGTH(arr1)) << endl;
	std::cout << "一番大きい要素" << std::endl;
	cout << *max_element(arr2, arr2 + ARRAY_LENGTH(arr2)) << endl;

}

// --------------------------------------------------------
// 値の確認
// --------------------------------------------------------
void outputTest()
{
	Console::WriteLine(L"Hello World");
	std::cout << "Hello" << " World" << std::endl;
	printf("%s\n", "Hello World");
}
