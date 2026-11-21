
import 'package:flutter/material.dart';

const Color salesPanel = Color(0xFF1B1917);
const Color salesCoffee = Color(0xFFB98252);
const Color salesCream = Color(0xFFE0B88E);
const Color salesMuted = Color(0xFFAAA19A);

class SalesScreen extends StatelessWidget {
  const SalesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _heading('CUSTOMER'),
          const SizedBox(height: 10),
          TextField(
            decoration: _decoration('Enter customer name',
                Icons.person_outline),
          ),
          const SizedBox(height: 26),

          _heading('ITEMS'),
          const SizedBox(height: 12),

          const _ItemRow(number: 1),
          const SizedBox(height: 10),
          const _ItemRow(number: 2),
          const SizedBox(height: 10),
          const _ItemRow(number: 3),

          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: null,
            icon: const Icon(Icons.add),
            label: const Text('ADD MORE'),
            style: OutlinedButton.styleFrom(
              foregroundColor: salesCream,
              disabledForegroundColor: salesCream,
              side: BorderSide(color: salesCoffee),
              padding: const EdgeInsets.symmetric(
                horizontal: 16, vertical: 13,
              ),
            ),
          ),

          const SizedBox(height: 25),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(19),
            decoration: BoxDecoration(
              color: salesPanel,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: salesCoffee.withValues(alpha: 0.25),
              ),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'TOTAL',
                  style: TextStyle(
                    color: salesCream,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
                Text(
                  'Rs. 0.00',
                  style: TextStyle(
                    color: salesCream,
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 25),
          _heading('BILL STATUS'),
          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: _statusButton(
                  'PAID',
                  Icons.check_circle_outline,
                  const Color(0xFF286344),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _statusButton(
                  'CREDIT',
                  Icons.account_balance_wallet_outlined,
                  const Color(0xFF5B4028),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _heading(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: salesCream,
        fontSize: 12,
        fontWeight: FontWeight.bold,
        letterSpacing: 1.3,
      ),
    );
  }

  InputDecoration _decoration(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: salesMuted),
      prefixIcon: Icon(icon, color: salesCoffee),
      filled: true,
      fillColor: salesPanel,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    );
  }

  Widget _statusButton(
    String label,
    IconData icon,
    Color color,
  ) {
    return Container(
      height: 54,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: Colors.white),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({required this.number});

  final int number;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 25,
          child: Text(
            '$number.',
            style: const TextStyle(
              color: salesCream,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        Expanded(
          child: Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: salesPanel,
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Row(
              children: [
                Expanded(
                  child: Text(
                    'Select item',
                    style: TextStyle(color: salesMuted),
                  ),
                ),
                Icon(
                  Icons.keyboard_arrow_down,
                  color: salesMuted,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 9),
        Container(
          width: 66,
          height: 52,
          decoration: BoxDecoration(
            color: salesPanel,
            borderRadius: BorderRadius.circular(11),
          ),
          alignment: Alignment.center,
          child: const Text(
            'Qty',
            style: TextStyle(color: salesMuted),
          ),
        ),
      ],
    );
  }
}
