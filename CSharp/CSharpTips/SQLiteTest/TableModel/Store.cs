using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;

namespace SQLiteTest.TableModel
{
    public class Store
    {
        public Store(string storeCd, string storeName, DateTime openDate, int numTemp, double realTemp, Byte[] blobTemp)
        {
            StoreCd = storeCd;
            StoreName = storeName;
            OpenDate = openDate;
            NumTemp = numTemp;
            RealTemp = realTemp;
            BlobTemp = blobTemp;
        }

        public Store()
        {
        }

        public string StoreCd { get; set; }
        public string StoreName { get; set; }
        public DateTime OpenDate { get; set; }
        public int NumTemp { get; set; }
        public double RealTemp { get; set; }
        public Byte[] BlobTemp { get; set; }
    }
}
