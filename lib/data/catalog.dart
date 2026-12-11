import '../models/models.dart';

/// The 10 stocks used across the app. Prices in paise.
const List<Stock> kStocks = [
  Stock('RELIANCE', 'Reliance Industries', 295000),
  Stock('TCS', 'Tata Consultancy Services', 390000),
  Stock('INFY', 'Infosys', 155000),
  Stock('HDFCBANK', 'HDFC Bank', 165000),
  Stock('ICICIBANK', 'ICICI Bank', 115000),
  Stock('SBIN', 'State Bank of India', 78000),
  Stock('ITC', 'ITC Ltd', 43000),
  Stock('LT', 'Larsen & Toubro', 350000),
  Stock('BHARTIARTL', 'Bharti Airtel', 140000),
  Stock('AXISBANK', 'Axis Bank', 115000),
];

Stock stockBySymbol(String s) => kStocks.firstWhere((e) => e.symbol == s);
