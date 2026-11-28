extends Entity

## Resource
func extract_resource() -> Array:
	if (resource_amount <= 0):
		return [0, resource_type];
	if (resource_amount < return_amt):
		return_amt = resource_amount;
	resource_amount -= return_amt;
	return [return_amt, resource_type];
