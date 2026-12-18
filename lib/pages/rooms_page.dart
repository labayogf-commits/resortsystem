import 'package:flutter/material.dart';

import '../models/room.dart';
import '../state/resort_controller.dart';
import '../widgets/app_format.dart';

class RoomsPage extends StatelessWidget {
  const RoomsPage({required this.controller, super.key});

  final ResortController controller;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Rooms',
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () => _editRoom(context),
                    icon: const Icon(Icons.add),
                    label: const Text('Add room'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '${controller.activeRoomCount} available for new reservations',
                style: const TextStyle(color: Colors.black54),
              ),
              const SizedBox(height: 20),
              if (controller.rooms.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Wala pang kuwarto. Magdagdag ng unang kuwarto.',
                    ),
                  ),
                )
              else
                LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth >= 900
                        ? 3
                        : constraints.maxWidth >= 560
                        ? 2
                        : 1;
                    return GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: controller.rooms.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        mainAxisExtent: 360,
                      ),
                      itemBuilder: (context, index) => _RoomCard(
                        room: controller.rooms[index],
                        onEdit: () =>
                            _editRoom(context, controller.rooms[index]),
                        onToggle: () =>
                            _toggleRoom(context, controller.rooms[index]),
                        onDelete: () =>
                            _deleteRoom(context, controller.rooms[index]),
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _editRoom(BuildContext context, [ResortRoom? room]) async {
    final draft = await showDialog<_RoomDraft>(
      context: context,
      builder: (_) => _RoomFormDialog(room: room),
    );
    if (draft == null) return;
    try {
      await controller.saveRoom(
        existing: room,
        name: draft.name,
        category: draft.category,
        capacity: draft.capacity,
        rate: draft.rate,
      );
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  Future<void> _toggleRoom(BuildContext context, ResortRoom room) async {
    try {
      await controller.toggleRoomAvailability(room);
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  Future<void> _deleteRoom(BuildContext context, ResortRoom room) async {
    try {
      await controller.deleteRoom(room);
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }
}

class _RoomCard extends StatefulWidget {
  const _RoomCard({
    required this.room,
    required this.onEdit,
    required this.onToggle,
    required this.onDelete,
  });

  final ResortRoom room;
  final VoidCallback onEdit;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  @override
  State<_RoomCard> createState() => _RoomCardState();
}

class _RoomCardState extends State<_RoomCard> {
  late final PageController _galleryController;
  int _photoIndex = 0;

  static const _standardPhotos = [
    'assets/images/rooms/standard-room-1.jpg',
    'assets/images/rooms/standard-room-2.jpg',
    'assets/images/rooms/standard-room-3.jpg',
  ];
  static const _villaPhotos = [
    'assets/images/rooms/villa-1.jpg',
    'assets/images/rooms/villa-2.jpg',
    'assets/images/rooms/villa-3.jpg',
  ];
  static const _suitePhotos = [
    'assets/images/rooms/villa-2.jpg',
    'assets/images/rooms/suite-1.jpg',
    'assets/images/rooms/standard-room-2.jpg',
  ];

  List<String> get _photos {
    final category = widget.room.category.toLowerCase();
    if (category.contains('villa') || category.contains('cottage')) {
      return _villaPhotos;
    }
    if (category.contains('suite') || category.contains('ocean')) {
      return _suitePhotos;
    }
    return _standardPhotos;
  }

  @override
  void initState() {
    super.initState();
    _galleryController = PageController();
  }

  @override
  void dispose() {
    _galleryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final room = widget.room;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 174,
            child: Stack(
              fit: StackFit.expand,
              children: [
                PageView.builder(
                  controller: _galleryController,
                  itemCount: _photos.length,
                  onPageChanged: (index) => setState(() => _photoIndex = index),
                  itemBuilder: (context, index) => Image.asset(
                    _photos[index],
                    fit: BoxFit.cover,
                    frameBuilder:
                        (context, child, frame, wasSynchronouslyLoaded) =>
                            frame != null || wasSynchronouslyLoaded
                            ? child
                            : Container(
                                color: const Color(0xFFE4EEF0),
                                alignment: Alignment.center,
                                child: const CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                    errorBuilder: (context, error, stack) => Container(
                      color: const Color(0xFFE4EEF0),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.bed_outlined,
                        size: 48,
                        color: Color(0xFF5E8190),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 10,
                  top: 0,
                  bottom: 0,
                  child: _GalleryArrow(
                    icon: Icons.chevron_left_rounded,
                    onPressed: () => _galleryController.previousPage(
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOut,
                    ),
                  ),
                ),
                Positioned(
                  right: 10,
                  top: 0,
                  bottom: 0,
                  child: _GalleryArrow(
                    icon: Icons.chevron_right_rounded,
                    onPressed: () => _galleryController.nextPage(
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOut,
                    ),
                  ),
                ),
                Positioned(
                  bottom: 10,
                  left: 0,
                  right: 0,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var index = 0; index < _photos.length; index++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: _photoIndex == index ? 18 : 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(
                              alpha: _photoIndex == index ? .98 : .65,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                    ],
                  ),
                ),
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: .42),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      '${_photoIndex + 1} / ${_photos.length}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          room.name,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                      PopupMenuButton<String>(
                        onSelected: (value) {
                          if (value == 'edit') widget.onEdit();
                          if (value == 'toggle') widget.onToggle();
                          if (value == 'delete') widget.onDelete();
                        },
                        itemBuilder: (context) => [
                          const PopupMenuItem(
                            value: 'edit',
                            child: Text('Edit room'),
                          ),
                          PopupMenuItem(
                            value: 'toggle',
                            child: Text(
                              room.isActive
                                  ? 'Mark maintenance'
                                  : 'Set available',
                            ),
                          ),
                          const PopupMenuItem(
                            value: 'delete',
                            child: Text('Delete room'),
                          ),
                        ],
                      ),
                    ],
                  ),
                  Text(
                    room.category,
                    style: const TextStyle(color: Colors.black54),
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      Icon(
                        Icons.people_outline,
                        size: 18,
                        color: Colors.grey.shade700,
                      ),
                      const SizedBox(width: 6),
                      Text('Up to ${room.capacity} guests'),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: (room.isActive ? Colors.green : Colors.orange)
                              .withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          room.isActive ? 'Available' : 'Maintenance',
                          style: TextStyle(
                            color: room.isActive
                                ? Colors.green.shade800
                                : Colors.orange.shade900,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${formatPeso(room.nightlyRate)} / night',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GalleryArrow extends StatelessWidget {
  const _GalleryArrow({required this.icon, required this.onPressed});
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Center(
    child: Material(
      color: Colors.black.withValues(alpha: .38),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: SizedBox(
          width: 31,
          height: 31,
          child: Icon(icon, color: Colors.white, size: 24),
        ),
      ),
    ),
  );
}

class _RoomDraft {
  const _RoomDraft({
    required this.name,
    required this.category,
    required this.capacity,
    required this.rate,
  });

  final String name;
  final String category;
  final int capacity;
  final double rate;
}

class _RoomFormDialog extends StatefulWidget {
  const _RoomFormDialog({this.room});

  final ResortRoom? room;

  @override
  State<_RoomFormDialog> createState() => _RoomFormDialogState();
}

class _RoomFormDialogState extends State<_RoomFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _capacity;
  late final TextEditingController _rate;
  late String _category;
  static const _categories = [
    'Standard',
    'Deluxe',
    'Family Villa',
    'Ocean Suite',
    'Cottage',
  ];

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.room?.name ?? '');
    _capacity = TextEditingController(
      text: widget.room?.capacity.toString() ?? '2',
    );
    _rate = TextEditingController(
      text: widget.room?.nightlyRate.toStringAsFixed(0) ?? '2500',
    );
    _category = _categories.contains(widget.room?.category)
        ? widget.room!.category
        : _categories.first;
  }

  @override
  void dispose() {
    _name.dispose();
    _capacity.dispose();
    _rate.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.room == null ? 'Add room' : 'Edit room'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Room name'),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter a room name.'
                    : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(labelText: 'Room type'),
                items: [
                  for (final category in _categories)
                    DropdownMenuItem(value: category, child: Text(category)),
                ],
                onChanged: (value) =>
                    setState(() => _category = value ?? _categories.first),
              ),
              TextFormField(
                controller: _capacity,
                decoration: const InputDecoration(labelText: 'Guest capacity'),
                keyboardType: TextInputType.number,
                validator: (value) =>
                    int.tryParse(value ?? '') == null || int.parse(value!) < 1
                    ? 'Enter a capacity of at least 1.'
                    : null,
              ),
              TextFormField(
                controller: _rate,
                decoration: const InputDecoration(
                  labelText: 'Rate per night (₱)',
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: (value) =>
                    double.tryParse(value ?? '') == null ||
                        double.parse(value!) <= 0
                    ? 'Enter a valid rate.'
                    : null,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Save')),
      ],
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      _RoomDraft(
        name: _name.text.trim(),
        category: _category,
        capacity: int.parse(_capacity.text),
        rate: double.parse(_rate.text),
      ),
    );
  }
}
