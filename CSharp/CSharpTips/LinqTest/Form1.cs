using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Data;
using System.Drawing;
using System.Linq;
using System.Text;
using System.Windows.Forms;

namespace LinqTest
{
    public partial class Form1 : Form
    {
        public Form1()
        {
            InitializeComponent();
        }

        private void button1_Click(object sender, EventArgs e)
        {
            MaximumPrice();
            MaximumPrice2();
            MostShortTitleBook();
            MostShortTitleBook2();
            AboveAverage();
            Distinct();
            SortByMultipleKeys();

            //ContainsSample();
            //GroupBySample();
            //GroupBySample2();
            //ToLookupSample();
        }

        /// <summary>
        /// 最高価格
        /// </summary>
        public void MaximumPrice()
        {
            Console.WriteLine("【MaximumPrice】");

            var price = Library.Books
                               .Where(b => b.CategoryId == 1)
                               .Max(b => b.Price);
            Console.WriteLine(price);

        }

        /// <summary>
        /// 最高価格（IList<Book>から抽出）
        /// </summary>
        public void MaximumPrice2()
        {
            Console.WriteLine("【MaximumPrice2】");

            var price = Library.Books2
                               .Where(b => b.CategoryId == 1)
                               .Max(b => b.Price);
            Console.WriteLine(price);

        }

        /// <summary>
        /// タイトルが最も短い本
        /// </summary>
        public void MostShortTitleBook()
        {
            Console.WriteLine("【MostShortTitleBook】");

            var min = Library.Books
                             .Min(x => x.Title.Length);
            var book = Library.Books
                              .First(b => b.Title.Length == min);

            Console.WriteLine(book);
        }

        /// <summary>
        /// タイトルが最も短い本（１文で抽出）
        /// </summary>
        public void MostShortTitleBook2()
        {
            Console.WriteLine("【MostShortTitleBook2】");

            var book = Library.Books
                              .First(b => b.Title.Length ==
                                          Library.Books.Min(x => x.Title.Length));
            Console.WriteLine(book);
        }

        /// <summary>
        /// 平均以上を抽出
        /// </summary>
        public void AboveAverage()
        {
            Console.WriteLine("【AboveAverage】");

            var average = Library.Books
                                 .Average(x => x.Price);
            var aboves = Library.Books
                                .Where(b => b.Price > average);

            foreach(var book in aboves)
            {
                Console.WriteLine(book);
            }

            // ラムダ式
            Console.WriteLine("【AboveAverage2】");
            aboves.ToList().ForEach(book => Console.WriteLine(book));

        }

        /// <summary>
        /// 重複を除く＆並び替え
        /// </summary>
        public void Distinct()
        {
            Console.WriteLine("【Distinct】");

            var query = Library.Books
                               .Select(x => x.PublishedYear)
                               .Distinct()
                               .OrderBy(y => y);
            foreach(var n in query)
                Console.WriteLine(n);
        }

        /// <summary>
        /// 複数のキーで並べ替える
        /// </summary>
        public void SortByMultipleKeys()
        {
            Console.WriteLine("【SortByMultipleKeys】");

            // カテゴリID（昇順）、発行年（降順）
            var books = Library.Books
                               .OrderBy(b => b.CategoryId)
                               .ThenByDescending(b => b.PublishedYear);

            books.ToList().ForEach(book => Console.WriteLine(book));


            Console.WriteLine("【SortByMultipleKeys2】");

            // カテゴリID（降順）、発行年（降順）、価格（昇順）
            books = Library.Books
                               .OrderByDescending(b => b.CategoryId)
                               .ThenByDescending(b => b.PublishedYear)
                               .ThenBy(b => b.Price);

            books.ToList().ForEach(book => Console.WriteLine(book));
        }

        public void ContainsSample()
        {
            Console.WriteLine("【ContainsSample】");

            var years = new int[] { 2013, 2016 };
            var books = Library.Books
                               .Where(b => years.Contains(b.PublishedYear));
            foreach(var book in books)
            {
                Console.WriteLine(book);
            }
        }


        public void GroupBySample()
        {
            Console.WriteLine("【GroupBySample】");

            var groups = Library.Books
                                .GroupBy(b => b.PublishedYear)
                                .OrderBy(g => g.Key);
            foreach(var g in groups)
            {
                Console.WriteLine($"{g.Key}年");
                foreach(var book in g)
                {
                    Console.WriteLine($"  {book}");
                }
            }
        }

        public void GroupBySample2()
        {
            Console.WriteLine("【GroupBySample2】");

            var selected = Library.Books
                                  .GroupBy(b => b.PublishedYear)
                                  .Select(group => group.OrderByDescending(b => b.Price)
                                                        .First())
                                  .OrderBy(o => o.PublishedYear);
            foreach(var book in selected)
            {
                Console.WriteLine($"{book.PublishedYear}年 {book.Title} ({book.Price})");
            }
        }


        public void ToLookupSample()
        {
            Console.WriteLine("【ToLookupSample】");

            var lookup = Library.Books
                                .ToLookup(b => b.PublishedYear);
            var books = lookup[2014];
            foreach(var book in books)
            {
                Console.WriteLine(book);
            }
        }

    }
}
