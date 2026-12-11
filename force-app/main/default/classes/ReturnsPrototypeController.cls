public with sharing class ReturnsPrototypeController {
    private static final String BRIGHTLINE_ACCOUNT_NAME = 'Brightline Mechanical';
    private static final String BRIGHTLINE_ORDER_NAME = 'DEMO-ORD-0001';
    private static final String STANDARD_ACCOUNT_NAME = 'Keller Facilities Group (standard fee unverified)';
    private static final Integer RETURN_WINDOW_DAYS = 30;
    @TestVisible private static final Map<String, String> APPROVED_LINE_NAMES_BY_PRODUCT = new Map<String, String>{
        'Fittings' => 'DEMO-LINE-0001',
        'Aerosol lubricant' => 'DEMO-LINE-0002',
        'Cordless drill' => 'DEMO-LINE-0003',
        'Cut-to-length hose' => 'DEMO-LINE-0004',
        'Fittings (second source line)' => 'DEMO-LINE-0005'
    };
    @TestVisible private static String testOrderName;
    @TestVisible private static Map<String, String> testExpectedLineNamesByProduct;
    // Fixed snapshot preserves the seeded demo eligibility state for the walkthrough.
    private static final Date DEMO_AS_OF_DATE = Date.newInstance(2026, 12, 11);
    private static final Set<String> NONRETURNABLE_CATEGORIES = new Set<String>{ 'CTL', 'SPO' };

    @AuraEnabled(cacheable=true)
    public static DemoScenario loadScenario() {
        String orderName = BRIGHTLINE_ORDER_NAME;
        Map<String, String> lineNamesByProduct = APPROVED_LINE_NAMES_BY_PRODUCT;
        if (Test.isRunningTest() && testOrderName != null && testExpectedLineNamesByProduct != null) {
            orderName = testOrderName;
            lineNamesByProduct = testExpectedLineNamesByProduct;
        }
        return loadScenarioForExpectedLines(orderName, lineNamesByProduct);
    }

    @TestVisible
    private static DemoScenario loadScenarioForExpectedLines(
        String requestedOrderName,
        Map<String, String> expectedLineNamesByProduct
    ) {
        List<Pinewick_Demo_Account__c> brightlineAccounts = [
            SELECT Id, Name, Account_Terms__c, Buyer_Name__c, Restocking_Fee_Pct__c
            FROM Pinewick_Demo_Account__c
            WHERE Name = :BRIGHTLINE_ACCOUNT_NAME
            WITH USER_MODE
            LIMIT 2
        ];
        List<Pinewick_Demo_Account__c> standardAccounts = [
            SELECT Id, Name, Account_Terms__c, Buyer_Name__c, Restocking_Fee_Pct__c
            FROM Pinewick_Demo_Account__c
            WHERE Name = :STANDARD_ACCOUNT_NAME
            WITH USER_MODE
            LIMIT 2
        ];
        if (brightlineAccounts.size() != 1 || standardAccounts.size() != 1) {
            throw loadError();
        }

        Pinewick_Demo_Account__c brightline = brightlineAccounts[0];
        Pinewick_Demo_Account__c standardAccount = standardAccounts[0];
        List<Pinewick_Demo_Order__c> orders = [
            SELECT Id, Name, Demo_Account__c
            FROM Pinewick_Demo_Order__c
            WHERE Demo_Account__c = :brightline.Id
            WITH USER_MODE
            LIMIT 2
        ];
        if (orders.size() != 1 || orders[0].Name != requestedOrderName) {
            throw loadError();
        }

        Pinewick_Demo_Order__c demoOrder = orders[0];
        List<Pinewick_Demo_Order_Line__c> sourceLines = [
            SELECT Id, Name, Category_Code__c, Product_Name__c, Ship_Date__c,
                   Shipped_Quantity__c, Unit_Of_Measure__c, Hazmat__c
            FROM Pinewick_Demo_Order_Line__c
            WHERE Demo_Order__c = :demoOrder.Id
            WITH USER_MODE
            ORDER BY Name
            LIMIT 50
        ];
        Set<String> expectedLineNames = expectedLineNamesByProduct == null
            ? new Set<String>()
            : new Set<String>(expectedLineNamesByProduct.values());
        if (expectedLineNamesByProduct == null
            || expectedLineNamesByProduct.size() != 5
            || expectedLineNames.size() != 5
            || sourceLines.size() != 5) {
            throw loadError();
        }

        Set<String> matchedLineNames = new Set<String>();
        Set<String> matchedProducts = new Set<String>();
        for (Pinewick_Demo_Order_Line__c sourceLine : sourceLines) {
            if (!expectedLineNames.contains(sourceLine.Name)
                || !isExpectedScenarioLine(sourceLine, expectedLineNamesByProduct)
                || !matchedLineNames.add(sourceLine.Name)
                || !matchedProducts.add(sourceLine.Product_Name__c)) {
                throw loadError();
            }
        }
        if (matchedLineNames.size() != 5 || !matchedLineNames.containsAll(expectedLineNames)) {
            throw loadError();
        }

        DemoScenario scenario = new DemoScenario();
        scenario.account = toAccountSummary(brightline);
        scenario.standardAccount = toAccountSummary(standardAccount);
        scenario.orderName = demoOrder.Name;
        scenario.returnWindowDays = RETURN_WINDOW_DAYS;
        scenario.evaluationDateText = String.valueOf(DEMO_AS_OF_DATE);
        scenario.lines = new List<DemoLine>();
        Integer sourceLineNumber = 0;
        for (Pinewick_Demo_Order_Line__c sourceLine : sourceLines) {
            sourceLineNumber++;
            scenario.lines.add(toDemoLine(sourceLine, sourceLineNumber, DEMO_AS_OF_DATE));
        }
        return scenario;
    }

    @TestVisible
    private static Boolean isExpectedScenarioLine(
        Pinewick_Demo_Order_Line__c line,
        Map<String, String> expectedLineNamesByProduct
    ) {
        Date recentShipDate = DEMO_AS_OF_DATE.addDays(-12);
        Date olderShipDate = DEMO_AS_OF_DATE.addDays(-40);
        return (lineNameMatches(line.Name, line.Product_Name__c, expectedLineNamesByProduct, 'Fittings')
                && line.Category_Code__c == 'FST'
                && line.Shipped_Quantity__c == 50
                && line.Unit_Of_Measure__c == 'each'
                && line.Ship_Date__c == recentShipDate
                && line.Hazmat__c == false)
            || (lineNameMatches(line.Name, line.Product_Name__c, expectedLineNamesByProduct, 'Aerosol lubricant')
                && line.Category_Code__c == 'CHM'
                && line.Shipped_Quantity__c == 4
                && line.Unit_Of_Measure__c == 'cases'
                && line.Ship_Date__c == recentShipDate
                && line.Hazmat__c == true)
            || (lineNameMatches(line.Name, line.Product_Name__c, expectedLineNamesByProduct, 'Cordless drill')
                && line.Category_Code__c == 'PWR'
                && line.Shipped_Quantity__c == 1
                && line.Unit_Of_Measure__c == 'each'
                && line.Ship_Date__c == olderShipDate
                && line.Hazmat__c == false)
            || (lineNameMatches(line.Name, line.Product_Name__c, expectedLineNamesByProduct, 'Cut-to-length hose')
                && line.Category_Code__c == 'CTL'
                && line.Shipped_Quantity__c == 30
                && line.Unit_Of_Measure__c == 'ft'
                && line.Ship_Date__c == recentShipDate
                && line.Hazmat__c == false)
            || (lineNameMatches(line.Name, line.Product_Name__c, expectedLineNamesByProduct, 'Fittings (second source line)')
                && line.Category_Code__c == 'FST'
                && line.Shipped_Quantity__c == 10
                && line.Unit_Of_Measure__c == 'each'
                && line.Ship_Date__c == recentShipDate
                && line.Hazmat__c == false);
    }

    @TestVisible
    private static Boolean lineNameMatches(
        String actualName,
        String productName,
        Map<String, String> expectedLineNamesByProduct,
        String expectedProductName
    ) {
        return expectedLineNamesByProduct.containsKey(expectedProductName)
            && expectedLineNamesByProduct.get(expectedProductName) == actualName
            && productName == expectedProductName;
    }

    private static AccountSummary toAccountSummary(Pinewick_Demo_Account__c sourceAccount) {
        AccountSummary result = new AccountSummary();
        result.name = sourceAccount.Name;
        result.buyer = sourceAccount.Buyer_Name__c;
        result.terms = sourceAccount.Account_Terms__c;
        result.restockingFeePercent = sourceAccount.Restocking_Fee_Pct__c;
        result.restockingFeeState = sourceAccount.Restocking_Fee_Pct__c == null ? 'unknown' : 'confirmed';
        return result;
    }

    @TestVisible
    private static DemoLine toDemoLine(Pinewick_Demo_Order_Line__c sourceLine, Integer sourceLineNumber, Date asOfDate) {
        DemoLine result = new DemoLine();
        result.id = sourceLine.Id;
        result.lineName = sourceLine.Name;
        result.sampleLineNumber = sourceLineNumber;
        result.productName = sourceLine.Product_Name__c;
        result.category = sourceLine.Category_Code__c;
        result.shippedQuantity = sourceLine.Shipped_Quantity__c;
        result.unitLabel = sourceLine.Unit_Of_Measure__c;
        result.requiresDropoff = sourceLine.Hazmat__c;

        if (sourceLine.Ship_Date__c == null) {
            result.daysSinceShip = null;
            result.eligible = false;
            result.ineligibleReason = Label.ReturnPrototype_MissingShipDate;
        } else {
            result.daysSinceShip = sourceLine.Ship_Date__c.daysBetween(asOfDate);
            if (NONRETURNABLE_CATEGORIES.contains(sourceLine.Category_Code__c)) {
                result.eligible = false;
                result.ineligibleReason = Label.ReturnPrototype_NonreturnableReason;
            } else if (result.daysSinceShip < 0 || result.daysSinceShip > RETURN_WINDOW_DAYS) {
                result.eligible = false;
                result.ineligibleReason = Label.ReturnPrototype_OutsideWindow.replace('{0}', String.valueOf(RETURN_WINDOW_DAYS));
            } else {
                result.eligible = true;
            }
        }
        return result;
    }

    private static AuraHandledException loadError() {
        return new AuraHandledException(Label.ReturnPrototype_LoadError);
    }

    public class DemoScenario {
        @AuraEnabled public AccountSummary account { get; set; }
        @AuraEnabled public AccountSummary standardAccount { get; set; }
        @AuraEnabled public String orderName { get; set; }
        @AuraEnabled public Integer returnWindowDays { get; set; }
        @AuraEnabled public String evaluationDateText { get; set; }
        @AuraEnabled public List<DemoLine> lines { get; set; }
    }

    public class AccountSummary {
        @AuraEnabled public String name { get; set; }
        @AuraEnabled public String buyer { get; set; }
        @AuraEnabled public String terms { get; set; }
        @AuraEnabled public Decimal restockingFeePercent { get; set; }
        @AuraEnabled public String restockingFeeState { get; set; }
    }

    public class DemoLine {
        @AuraEnabled public Id id { get; set; }
        @AuraEnabled public String lineName { get; set; }
        @AuraEnabled public Integer sampleLineNumber { get; set; }
        @AuraEnabled public String productName { get; set; }
        @AuraEnabled public String category { get; set; }
        @AuraEnabled public Decimal shippedQuantity { get; set; }
        @AuraEnabled public String unitLabel { get; set; }
        @AuraEnabled public Integer daysSinceShip { get; set; }
        @AuraEnabled public Boolean requiresDropoff { get; set; }
        @AuraEnabled public Boolean eligible { get; set; }
        @AuraEnabled public String ineligibleReason { get; set; }
    }
}
