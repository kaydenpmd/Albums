#!/bin/bash
# LAB (albums-lab, Dec 30, 2026): never merged. What stays under the finger when a drag takes three albums: each way to give it pictures in the lab's own app, and then Albums with the build before (Sideways) and with a picture for every item (Pictures).
mkdir -p out; exec > >(tee out/console.txt) 2>&1
. lab/common.sh
unpack Sideways Pictures
device ipad 'iPad Air 11-inch \(M\d+\)'; settings dark large
run -setup SetupTests/testFullScreenApps
APP=Host LIMIT=700 film stack DragTests/testStack
install Sideways; film chosen-before DragTests/testDragChosen
install Pictures; film chosen-after DragTests/testDragChosen
cat out/*/log.txt
