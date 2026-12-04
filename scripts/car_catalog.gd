class_name CarCatalog
## Buyable, drivable car lineup for the garage. `speed` / `accel` scale the
## arcade vehicle's top speed and acceleration; prices gate progression.

const CARS: Array[Dictionary] = [
	{"id": "taxi", "name": "Costa Cab", "path": "res://assets/models/cars/Taxi.fbx", "price": 0, "speed": 0.92, "accel": 0.95},
	{"id": "compact", "name": "Vista Compact", "path": "res://assets/models/cars/NormalCar1.fbx", "price": 800, "speed": 0.96, "accel": 1.0},
	{"id": "sedan", "name": "Palma Sedan", "path": "res://assets/models/cars/NormalCar2.fbx", "price": 1500, "speed": 1.0, "accel": 1.05},
	{"id": "suv", "name": "Verdugo SUV", "path": "res://assets/models/cars/SUV.fbx", "price": 2600, "speed": 0.9, "accel": 0.85},
	{"id": "gt", "name": "Cheetah GT", "path": "res://assets/models/cars/SportsCar.fbx", "price": 5000, "speed": 1.25, "accel": 1.3},
	{"id": "furia", "name": "Furia R", "path": "res://assets/models/cars/SportsCar2.fbx", "price": 8000, "speed": 1.4, "accel": 1.45},
]


static func by_id(id: String) -> Dictionary:
	for c in CARS:
		if c.id == id:
			return c
	return CARS[0]
