import 'package:flutter/material.dart';
import 'package:listmate/models/place.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:listmate/theme/listmate_palette.dart';

class PlaceSelectionDialog extends StatelessWidget {
  final List<Place> places;

  const PlaceSelectionDialog({Key? key, required this.places}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16.0),
      ),
      elevation: 0,
      backgroundColor: Colors.transparent,
      child: _buildDialogContent(context),
    );
  }

  Widget _buildDialogContent(BuildContext context) {
    return Container(
      // กำหนดความกว้างของ Dialog 
      width: MediaQuery.of(context).size.width * 0.8,
      decoration: BoxDecoration(
        color: const Color.fromARGB(255, 255, 255, 255),
        borderRadius: BorderRadius.circular(16.0),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(
              color: ListmatePalette.primary,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(16.0),
                topRight: Radius.circular(16.0),
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.location_on, color: Color.fromARGB(225, 255, 255, 255)),
                const SizedBox(width: 8),
                Text(
                  'เลือกสถานที่ใกล้เคียง',
                  style: GoogleFonts.kanit(
                    fontSize: 18,
                    color: const Color.fromARGB(255, 255, 255, 255),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),

          //ส่วนของรายการที่เลื่อนได้
          SizedBox(
            height: 250,
            child: ListView.separated(
              itemCount: places.length,
              itemBuilder: (context, index) {
                final place = places[index];
                return InkWell(
                  onTap: () {
                    Navigator.pop(context, place);
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                    child: Text(
                      place.name,
                      style: GoogleFonts.kanit(fontSize: 17),
                    ),
                  ),
                );
              },
              separatorBuilder: (context, index) {
                return const Divider(height: 1, indent: 16, endIndent: 16);
              },
            ),
          ),
        ],
      ),
    );
  }
}