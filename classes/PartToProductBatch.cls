global class PartToProductBatch implements Database.Batchable<SObject>, Schedulable {
    
    global Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator([
            SELECT Id, Name, Part_Number__c, Active__c, Product__c
            FROM SQX_Part__c
            WHERE Active__c = true AND Product__c = null
        ]);
    }

    global void execute(Database.BatchableContext bc, List<SObject> scope) {
        List<Product2> productsToInsert = new List<Product2>();
        List<SQX_Part__c> partsToUpdate = new List<SQX_Part__c>();

        Map<String, Product2> existingProducts = new Map<String, Product2>();

        for (SQX_Part__c part : (List<SQX_Part__c>)scope) {
            existingProducts.put(part.Name + '_' + part.Part_Number__c, null);
        }

        // Query existing products
        Set<String> productKeys = new Set<String>();
        for (SQX_Part__c part : (List<SQX_Part__c>)scope) {
            productKeys.add(part.Name + '_' + part.Part_Number__c);
        }
        
        List<Product2> foundProducts = [
            SELECT Id, Name, ProductCode
            FROM Product2
            WHERE IsActive = true
        ];
        
        for (Product2 prod : foundProducts) {
            String key = prod.Name + '_' + prod.ProductCode;
            if (productKeys.contains(key)) {
                existingProducts.put(key, prod);
            }
        }

        for (Product2 prod : foundProducts) {
            existingProducts.put(prod.Name + '_' + prod.ProductCode, prod);
        }

        for (SQX_Part__c part : (List<SQX_Part__c>)scope) {
            String key = part.Name + '_' + part.Part_Number__c;
            Product2 matchedProduct = existingProducts.get(key);

            if (matchedProduct != null) {
                part.Product__c = matchedProduct.Id;
            } else {
                Product2 newProd = new Product2(
                    Name = part.Name,
                    ProductCode = part.Part_Number__c,
                    IsActive = true
                );
                productsToInsert.add(newProd);
                existingProducts.put(key, newProd);
            }

            partsToUpdate.add(part);
        }

        if (!productsToInsert.isEmpty()) {
            insert productsToInsert;

            // Update parts with newly inserted product IDs
            for (SQX_Part__c part : partsToUpdate) {
                String key = part.Name + '_' + part.Part_Number__c;
                if (existingProducts.get(key) != null) {
                    part.Product__c = existingProducts.get(key).Id;
                }
            }
        }

        if (!partsToUpdate.isEmpty()) {
            update partsToUpdate;
        }
    }

    global void finish(Database.BatchableContext bc) {}

    // Schedule logic
    global void execute(SchedulableContext sc) {
        PartToProductBatch batch = new PartToProductBatch();
        Database.executeBatch(batch, 50);
    }
}