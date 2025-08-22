@isTest
private class PartToProductBatchTest {

    @testSetup
    static void setupData() {
        // Setup data once for all test methods if needed in future
    }

    @isTest
    static void testBatchWithExistingProduct() {
        // Insert existing product
        Product2 existingProduct = new Product2(
            Name = 'TestPart', 
            ProductCode = 'P001', 
            IsActive = true
        );
        insert existingProduct;

        // Insert matching part
        SQX_Part__c part = new SQX_Part__c(
            Name = 'TestPart', 
            Part_Number__c = 'P001', 
            Active__c = true
        );
        insert part;

        System.runAs(new User(Id = UserInfo.getUserId())) {
            Test.startTest();
            Database.executeBatch(new PartToProductBatch(), 50);
            Test.stopTest();
        }

        // Assert that the part is now linked to the product
        part = [SELECT Product__c FROM SQX_Part__c WHERE Id = :part.Id];
        System.assertEquals(existingProduct.Id, part.Product__c, 'Part should link to existing product');
    }

    @isTest
    static void testBatchCreatesNewProduct() {
        // Insert part that has no matching product
        SQX_Part__c part = new SQX_Part__c(
            Name = 'UniquePart', 
            Part_Number__c = 'NEW001', 
            Active__c = true
        );
        insert part;

        System.runAs(new User(Id = UserInfo.getUserId())) {
            Test.startTest();
            Database.executeBatch(new PartToProductBatch(), 50);
            Test.stopTest();
        }

        // Verify Product__c is populated
        part = [SELECT Product__c FROM SQX_Part__c WHERE Id = :part.Id];
        System.assertNotEquals(null, part.Product__c, 'Product should have been created and linked');

        // Verify actual product was created
        Product2 newProd = [SELECT Name, ProductCode FROM Product2 WHERE Id = :part.Product__c];
        System.assertEquals('UniquePart', newProd.Name);
        System.assertEquals('NEW001', newProd.ProductCode);
    }

    @isTest
    static void testScheduledExecution() {
        // Schedule the batch to run now
        String cron = '0 0 0 1 1 ? 2050'; // Future date, safe for test

        Test.startTest();
        String jobId = System.schedule('Test Scheduled Batch', cron, new PartToProductBatch());
        Test.stopTest();

        System.assertNotEquals(null, jobId, 'Scheduled job should return a job ID');
    }
}